import AppKit
import Carbon
import Network
import ServiceManagement

@main
@MainActor
enum DeepRemoteViewerApp {
    static func main() {
        if Bundle.main.bundleURL.pathExtension == "app", Bundle.main.bundleIdentifier != AppIdentity.current.bundleID {
            fputs("The application bundle does not match this build.\n", stderr)
            exit(1)
        }
        if CommandLine.arguments.contains("--daemon") {
            PrivilegedInputDaemon.run()
        }
        if DeepRemoteViewerCLI.shouldHandle(CommandLine.arguments) {
            DeepRemoteViewerCLI.run(CommandLine.arguments)
        }
        if CommandLine.arguments.count == 1 {
            DeepRemoteViewerCLI.activateExistingIfRunning()
        }
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let host = HostController()
    private let updater: AppUpdater
    private var preferences = ViewerPreferences()
    var statusItem: NSStatusItem!

    init(updater: AppUpdater? = nil) {
        self.updater = updater ?? .shared
        super.init()
    }
    private var server: HostHTTPServer!
    private var startupError: String?
    private var peers: [DesktopPeer] = []
    private var discoveryMessage: String = AppLanguage.t("menu.looking")
    private var menuDiscoveryGen: UInt64 = 0
    private weak var openMenu: NSMenu?
    var mainWindow: MainWindowController?
    private var recent: [String: String] {
        get { UserDefaults.standard.dictionary(forKey: "RecentDesktopNames") as? [String: String] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "RecentDesktopNames") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if !DRV_RELEASE_APP || DRV_UI_TEST
        let uiTestMode = UITestHarness.isEnabled(CommandLine.arguments)
        let localHostTest = CommandLine.arguments.contains("--ui-host")
        if uiTestMode { preferences = UITestHarness.preferences }
        #else
        let uiTestMode = false
        let localHostTest = false
        #endif
        NSApp.appearance = preferences.appearance.appKitAppearance
        let headlessLaunch = CommandLine.arguments.contains("--headless")
        let loginLaunch = headlessLaunch || NSAppleEventManager.shared().currentAppleEvent?
            .paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == AEKeyword(keyAELaunchedAsLogInItem)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = Self.makeStatusBarIcon()
        statusItem.button?.toolTip = AppLanguage.displayName
        if AppIdentity.current.isDev {
            statusItem.button?.title = " Dev"
            statusItem.button?.imagePosition = .imageLeading
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        let defaults = UserDefaults.standard
        if !AppIdentity.current.isDev && !uiTestMode && !defaults.bool(forKey: "ConfiguredLoginItem") {
            let loginItem = SMAppService.mainApp
            do {
                if loginItem.status != .enabled && loginItem.status != .requiresApproval {
                    try loginItem.register()
                }
                defaults.set(true, forKey: "ConfiguredLoginItem")
            } catch {
                NSLog("Deep Remote Viewer login item: %@", error.localizedDescription)
            }
        }

        let resources = Bundle.main.resourceURL!.appendingPathComponent("Web")
        server = HostHTTPServer(
            webRoot: resources,
            port: uiTestMode && !localHostTest ? 0 : TSAccess.localPort,
            handler: { [host] request in
                await host.handle(request)
            },
            createUpload: { [host] filename, destination, relativePath, transferId, isDirectory, destinationPath in
                try await MainActor.run {
                    try host.transfer.createUploadFileWithLease(
                        filename: filename,
                        destination: destination,
                        relativePath: relativePath,
                        transferId: transferId,
                        isDirectory: isDirectory,
                        destinationPath: destinationPath
                    )
                }
            },
            downloadLookup: { [host] token in
                await MainActor.run {
                    guard let entry = host.transfer.download(for: token) else { return nil }
                    return (entry.url, entry.name)
                }
            }
        )
        host.onDirectConfigChanged = { [server] config, done in
            guard let server else { done(nil); return }
            Task {
                do {
                    try await server.configureDirect(config)
                    await MainActor.run { done(nil) }
                } catch {
                    await MainActor.run { done(error) }
                }
            }
        }
        Task {
            do { try await server.run() }
            catch {
                startupError = error.localizedDescription
                NSLog("Deep Remote Viewer HTTP: %@", error.localizedDescription)
            }
        }
        if !loginLaunch { showMainWindow(refreshPeers: false) }
        #if !DRV_RELEASE_APP || DRV_UI_TEST
        if uiTestMode {
            Task { @MainActor [weak self] in
                guard let self else { return }
                do { try await self.server.waitUntilListening() }
                catch {
                    fputs("[ui-test] server failed\n", stderr)
                    exit(1)
                }
                // The paired host test drives the real loopback API and CLI without
                // starting Serve, registering at login, or restoring saved displays.
                if localHostTest { return }
                UITestHarness.run(delegate: self, args: CommandLine.arguments)
            }
            return
        }
        #endif
        Task { [weak self] in
            guard let self else { return }
            do {
                try await self.server.waitUntilListening()
                if self.host.directConfig.enabled {
                    self.host.updateDirect(enabled: true) { [weak self] result in
                        if case .failure(let error) = result {
                            NSLog("Deep Remote Viewer Direct Network: %@", error.localizedDescription)
                        } else {
                            self?.mainWindow?.model.refreshLocal()
                        }
                    }
                }
                Task { [weak self] in
                    guard let self else { return }
                    do { try await self.host.displays.restoreVirtual() }
                    catch { self.host.displayError = error.localizedDescription }
                    self.mainWindow?.model.refreshLocal()
                }
                self.updater.startAutomaticChecks()
                self.startTailnetObservers()
                await self.connectTailnet()
            } catch {
                self.startupError = error.localizedDescription
            }
        }
    }

    private var logTailnetErrors = false
    private lazy var tailnetRecovery = TailnetRecoveryController(
        sync: { [weak self] in
            guard let self else { return true }
            return await self.executeTailnetSync(logErrors: self.logTailnetErrors)
        }
    )
    private var wakeObserver: NSObjectProtocol?
    private var pathMonitor: NWPathMonitor?
    private let pathMonitorQueue = DispatchQueue(label: AppIdentity.current.bundleID + ".path-monitor", qos: .utility)
    private var lastNetworkPathStatus: NWPath.Status?

    private func startTailnetObservers() {
        if wakeObserver == nil {
            wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didWakeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.tailnetRecovery.handleWake()
                }
            }
        }
        if pathMonitor == nil {
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { [weak self] path in
                let status = path.status
                DispatchQueue.main.async {
                    guard let self else { return }
                    let hadInitialSnapshot = self.lastNetworkPathStatus != nil
                    self.lastNetworkPathStatus = status
                    if hadInitialSnapshot && status == .satisfied {
                        self.tailnetRecovery.handleNetworkSatisfied(isConnected: self.host.access != nil)
                    }
                }
            }
            monitor.start(queue: pathMonitorQueue)
            pathMonitor = monitor
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        tailnetRecovery.stop()
        menuDiscoveryGen &+= 1
        pathMonitor?.cancel()
        pathMonitor = nil
        if let wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
            self.wakeObserver = nil
        }
    }

    private func connectTailnet() async {
        await syncTailnetStatus(logErrors: true)
        mainWindow?.model.refreshPeers(skipSync: true)
    }

    private func syncTailnetStatus(logErrors: Bool = false) async {
        #if !DRV_RELEASE_APP || DRV_UI_TEST
        if UITestHarness.isEnabled(CommandLine.arguments) { return }
        #endif
        if logErrors { logTailnetErrors = true }
        await tailnetRecovery.performSync()
    }

    private func executeTailnetSync(logErrors: Bool) async -> Bool {
        let wasConnected = host.access != nil
        do {
            let access = try await TSAccess.connectWithGrace(wasConnected: wasConnected)
            guard !Task.isCancelled else { return host.access != nil }
            await server.setRemoteURL(access.url)
            host.access = access
            host.networkError = nil
        } catch is CancellationError {
            return host.access != nil
        } catch {
            guard !Task.isCancelled else { return host.access != nil }
            await server.setRemoteURL(nil)
            host.access = nil
            host.networkError = error.localizedDescription
            if logErrors {
                NSLog("Deep Remote Viewer Tailscale: %@", error.localizedDescription)
            }
        }
        mainWindow?.model.refreshLocal()
        return host.access != nil
    }

    private static let peerItemTag = 100

    private func makePeerItems() -> [NSMenuItem] {
        if peers.isEmpty {
            let item = NSMenuItem(title: discoveryMessage, action: nil, keyEquivalent: "")
            item.tag = Self.peerItemTag
            return [item]
        }
        return peers.map { peer in
            let incoming = host.media.isControlled(by: peer.id)
            let title: String
            if incoming { title = AppLanguage.t("menu.controlling", ["name": peer.name]) }
            else if peer.available { title = peer.name }
            else { title = AppLanguage.t("menu.unavailable", ["name": peer.name]) }
            let item = NSMenuItem(title: title,
                                  action: peer.available ? #selector(openDesktop(_:)) : nil,
                                  keyEquivalent: "")
            item.target = self
            item.representedObject = peer.id
            item.tag = Self.peerItemTag
            return item
        }
    }

    private func updatePeerItemsInPlace(in menu: NSMenu) {
        let desired = makePeerItems()
        let existingIndices = menu.items.indices.filter { menu.items[$0].tag == Self.peerItemTag }
        guard let firstIndex = existingIndices.first else { return }

        if existingIndices.count == desired.count {
            for (idx, next) in zip(existingIndices, desired) {
                let current = menu.items[idx]
                if current.title != next.title { current.title = next.title }
                if current.action != next.action { current.action = next.action }
                current.target = next.target
                current.representedObject = next.representedObject
            }
            return
        }

        for idx in existingIndices.reversed() {
            menu.removeItem(at: idx)
        }
        for (offset, item) in desired.enumerated() {
            menu.insertItem(item, at: firstIndex + offset)
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let title = startupError ?? (host.access == nil
            ? AppLanguage.t("menu.local")
            : AppLanguage.t("menu.connected", ["count": "\(host.media.sessionCount)"]))
        menu.addItem(withTitle: title, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        for item in makePeerItems() {
            menu.addItem(item)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: AppLanguage.t("menu.open"), action: #selector(openMainWindow), keyEquivalent: "").target = self
        menu.addItem(withTitle: AppLanguage.t("settings.title") + "…", action: #selector(openSettings), keyEquivalent: ",").target = self
        if host.networkError != nil {
            menu.addItem(withTitle: AppLanguage.t("menu.connectTailscale"), action: #selector(connectAgain), keyEquivalent: "").target = self
        }
        let updateTitle: String?
        switch updater.state {
        case .available(let release):
            updateTitle = AppLanguage.t("menu.updateAvailable", ["version": release.version])
        case .downloading(let version, let progress):
            updateTitle = AppLanguage.t("update.downloading", ["version": version, "pct": "\(Int(progress * 100))"])
        case .verifying:
            updateTitle = AppLanguage.t("update.verifying")
        case .installing:
            updateTitle = AppLanguage.t("update.installing")
        case .idle, .checking, .error:
            updateTitle = nil
        }
        if let updateTitle {
            menu.addItem(withTitle: updateTitle, action: #selector(checkForUpdates), keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: AppLanguage.t("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func checkForUpdates() {
        switch updater.state {
        case .available(let release):
            updater.install(release: release)
        case .idle, .error:
            updater.checkForUpdates(manual: true)
        case .checking, .downloading, .verifying, .installing:
            break
        }
        showMainWindow(refreshPeers: false)
    }

    func menuWillOpen(_ menu: NSMenu) {
        menuDiscoveryGen &+= 1
        openMenu = menu
        let gen = menuDiscoveryGen
        PeerDiscovery.discover(recent: recent) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, let menu = self.openMenu, self.menuDiscoveryGen == gen else { return }
                switch result {
                case .success(let found):
                    self.peers = found
                    self.discoveryMessage = AppLanguage.t("menu.noPeers")
                case .failure(let error):
                    self.peers = []
                    self.discoveryMessage = error.localizedDescription
                }
                self.updatePeerItemsInPlace(in: menu)
            }
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        menuDiscoveryGen &+= 1
        if openMenu === menu { openMenu = nil }
    }

    @objc private func openDesktop(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        openPeer(id: id, fallbackTitle: sender.title)
    }

    nonisolated static let chromiumAppModeBundleIDs: [String] = [
        "com.google.Chrome",
        "com.google.Chrome.beta",
        "com.google.Chrome.dev",
        "com.google.Chrome.canary",
        "com.microsoft.edgemac",
        "com.microsoft.edgemac.Beta",
        "com.microsoft.edgemac.Dev",
        "com.microsoft.edgemac.Canary",
        "com.brave.Browser",
        "com.brave.Browser.beta",
        "com.brave.Browser.nightly",
        "org.chromium.Chromium",
        "net.imput.helium",
        "com.vivaldi.Vivaldi",
        "com.vivaldi.Vivaldi.snapshot"
    ]

    nonisolated static func isRecognizedChromiumAppModeBundleID(_ bundleID: String) -> Bool {
        let lower = bundleID.lowercased()
        return chromiumAppModeBundleIDs.contains { $0.lowercased() == lower }
    }

    private static let windowMenuTitles = [
        "Window", "窗口", "視窗", "ウィンドウ", "윈도우",
        "Fenster", "Fenêtre", "Ventana", "Finestra", "Janela",
        "Окно", "Okno", "Venster", "Fönster", "Vindue", "Ikkuna", "Pencere"
    ]

    private static func axString(_ el: AXUIElement, _ attr: String) -> String? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &ref) == .success else { return nil }
        return ref as? String
    }

    private static func axElements(_ el: AXUIElement, _ attr: String) -> [AXUIElement]? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &ref) == .success else { return nil }
        return ref as? [AXUIElement]
    }

    private static func matchesViewerTitle(_ title: String, prefixes: [String]) -> Bool {
        let lower = title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard lower.contains("deep remote viewer") else { return false }
        return prefixes.contains { lower.hasPrefix($0) }
    }

    private func focusViewerWindowViaWindowMenu(axApp: AXUIElement, app: NSRunningApplication, prefixes: [String]) -> Bool {
        var menuBarRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXMenuBarAttribute as CFString, &menuBarRef) == .success,
              let menuBarRef,
              let barItems = Self.axElements(menuBarRef as! AXUIElement, kAXChildrenAttribute),
              !barItems.isEmpty else { return false }

        let windowBarItem = barItems.first { item in
            Self.axString(item, kAXTitleAttribute).map { Self.windowMenuTitles.contains($0) } ?? false
        } ?? (barItems.count >= 2 ? barItems[barItems.count - 2] : nil)
        guard let windowBarItem,
              let windowMenu = Self.axElements(windowBarItem, kAXChildrenAttribute)?.first,
              let menuItems = Self.axElements(windowMenu, kAXChildrenAttribute) else { return false }

        for item in menuItems {
            guard let title = Self.axString(item, kAXTitleAttribute),
                  Self.matchesViewerTitle(title, prefixes: prefixes) else { continue }
            if let children = Self.axElements(item, kAXChildrenAttribute), !children.isEmpty { continue }
            if AXUIElementPerformAction(item, kAXPressAction as CFString) == .success {
                app.activate(options: [.activateIgnoringOtherApps])
                return true
            }
        }
        return false
    }

    private func focusExistingViewerWindow(peerName: String, host: String?, browser: URL) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let prefixes = [peerName, host]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { $0.lowercased() + " \u{00B7}" }
        guard !prefixes.isEmpty else { return false }
        for app in NSWorkspace.shared.runningApplications {
            guard app.bundleURL?.standardizedFileURL == browser.standardizedFileURL else { continue }
            let axApp = AXUIElementCreateApplication(app.processIdentifier)
            if let windows = Self.axElements(axApp, kAXWindowsAttribute) {
                for window in windows {
                    guard let title = Self.axString(window, kAXTitleAttribute),
                          Self.matchesViewerTitle(title, prefixes: prefixes) else { continue }
                    var minRef: CFTypeRef?
                    if AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute as CFString, &minRef) == .success,
                       (minRef as? Bool) == true {
                        _ = AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
                    }
                    _ = AXUIElementPerformAction(window, kAXRaiseAction as CFString)
                    app.activate(options: [.activateIgnoringOtherApps])
                    return true
                }
            }
            // Check the app's Window menu for windows in fullscreen Spaces.
            if focusViewerWindowViaWindowMenu(axApp: axApp, app: app, prefixes: prefixes) {
                return true
            }
        }
        return false
    }

    private var openingPeerIDs: [String] = [] {
        didSet { hubModel?.connectingPeerIDs = openingPeerIDs }
    }
    private weak var hubModel: HubViewModel?

    private func openViewerURL(
        _ url: URL,
        peerName: String,
        completion: @escaping @MainActor ((opened: Bool, focusedExisting: Bool)) -> Void
    ) {
        guard let browser = preferences.target(for: url) else {
            completion((false, false))
            return
        }
        if preferences.reuseWindow,
           focusExistingViewerWindow(peerName: peerName, host: url.host, browser: browser) {
            completion((true, true))
            return
        }

        // Preserve standalone mode for supported Chromium browsers. All fallbacks
        // stay in the chosen browser, even if the system default changes mid-launch.
        let openNormally = {
            NSWorkspace.shared.open([url], withApplicationAt: browser, configuration: .init()) { app, _ in
                DispatchQueue.main.async { completion((app != nil, false)) }
            }
        }
        guard let bundle = Bundle(url: browser), let id = bundle.bundleIdentifier,
              Self.isRecognizedChromiumAppModeBundleID(id) else {
            openNormally()
            return
        }
        let arguments = ["--app=\(url.absoluteString)"]
        if !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty,
           let executable = bundle.executableURL {
            let proc = Process()
            proc.executableURL = executable
            proc.arguments = arguments
            proc.standardOutput = FileHandle.nullDevice
            proc.standardError = FileHandle.nullDevice
            do {
                try proc.run()
                completion((true, false))
            } catch {
                openNormally()
            }
        } else {
            let config = NSWorkspace.OpenConfiguration()
            config.arguments = arguments
            NSWorkspace.shared.openApplication(at: browser, configuration: config) { app, _ in
                DispatchQueue.main.async {
                    if app != nil { completion((true, false)) }
                    else { openNormally() }
                }
            }
        }
    }

    private func openPeer(id: String, fallbackTitle: String) {
        guard !openingPeerIDs.contains(id) else { return }
        openingPeerIDs.append(id)
        let presentError: @MainActor (Error) -> Void = { [weak self] error in
            guard let self else { return }
            self.openingPeerIDs.removeAll { $0 == id }
            NonModalAlert.presentError(
                tag: "open-peer-failed",
                title: AppLanguage.t("alert.openFailed", ["name": fallbackTitle]),
                summary: AppLanguage.t("alert.checkTailscale"),
                context: "Open remote desktop (\(fallbackTitle))",
                rawError: error.localizedDescription,
                status: "peer=\(fallbackTitle), tailscaleConnected=\(self.host.access != nil), networkError=\(self.host.networkError ?? "none")"
            )
        }
        TSAccess.peers { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                switch result {
                case .failure(let error):
                    presentError(error)
                case .success(let nodes):
                    guard let node = nodes.first(where: { $0.ID == id && $0.Online }),
                          let url = node.url else {
                        presentError(CocoaError(.fileNoSuchFile))
                        return
                    }
                    let peerName = self.peers.first { $0.id == id }?.name ?? fallbackTitle
                    self.openViewerURL(url, peerName: peerName) { [weak self] openResult in
                        guard let self else { return }
                        guard openResult.opened else {
                            self.openingPeerIDs.removeAll { $0 == id }
                            let alert = NSAlert()
                            alert.messageText = AppLanguage.t("alert.openFailed", ["name": peerName])
                            alert.informativeText = AppLanguage.t("browser.failed")
                            alert.addButton(withTitle: AppLanguage.t("settings.browser"))
                            alert.addButton(withTitle: AppLanguage.t("settings.cancel"))
                            NSApp.activate(ignoringOtherApps: true)
                            if alert.runModal() == .alertFirstButtonReturn {
                                self.ensureMainWindow().showSettings(.browser)
                            }
                            return
                        }
                        self.recent[id] = peerName
                        self.hubModel?.setPeerViewing(id: id, viewing: true)
                        let cooldown: TimeInterval = openResult.focusedExisting ? 0.5 : 3.0
                        DispatchQueue.main.asyncAfter(deadline: .now() + cooldown) { [weak self] in
                            PeerDiscovery.probeViewing(url: url) { actual in
                                DispatchQueue.main.async {
                                    guard let self else { return }
                                    if let actual {
                                        self.hubModel?.setPeerViewing(id: id, viewing: actual)
                                    }
                                    self.openingPeerIDs.removeAll { $0 == id }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    @objc func openMainWindow() {
        showMainWindow(refreshPeers: true)
    }

    func showMainWindow(refreshPeers: Bool) {
        ensureMainWindow().show(refreshPeers: refreshPeers)
    }

    @objc private func openSettings() {
        ensureMainWindow().showSettings()
    }

    private func ensureMainWindow() -> MainWindowController {
        if let mainWindow { return mainWindow }
        let model = HubViewModel(
            host: host,
            updater: updater,
            settings: SettingsModel(preferences: preferences),
            onSyncTailnet: { [weak self] done in
                Task {
                    await self?.syncTailnetStatus()
                    done()
                }
            },
            onOpenPeer: { [weak self] peer in self?.openPeer(id: peer.id, fallbackTitle: peer.name) },
            onPeersUpdated: { [weak self] found in
                self?.peers = found
                self?.discoveryMessage = AppLanguage.t("menu.noPeers")
            },
            readRecent: { [weak self] in self?.recent ?? [:] }
        )
        model.connectingPeerIDs = openingPeerIDs
        hubModel = model
        let controller = MainWindowController(model: model)
        mainWindow = controller
        return controller
    }

    @objc private func connectAgain() { Task { await connectTailnet() } }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openMainWindow()
        return false
    }

    private static func makeStatusBarIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            NSColor.black.setFill()
            NSColor.black.setStroke()
            // Mirror the D and pointer from the application icon at menu-bar size.
            let screen = CGMutablePath()
            screen.move(to: CGPoint(x: 9, y: 15))
            screen.addLine(to: CGPoint(x: 2, y: 15))
            screen.addLine(to: CGPoint(x: 2, y: 3))
            screen.addLine(to: CGPoint(x: 9, y: 3))
            screen.addCurve(to: CGPoint(x: 15, y: 9), control1: CGPoint(x: 13, y: 3), control2: CGPoint(x: 15, y: 5))
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.setLineWidth(2)
            ctx.addPath(screen)
            ctx.strokePath()
            ctx.move(to: CGPoint(x: 7, y: 7))
            ctx.addLine(to: CGPoint(x: 17, y: 11))
            ctx.addLine(to: CGPoint(x: 14, y: 12))
            ctx.addLine(to: CGPoint(x: 17, y: 15))
            ctx.addLine(to: CGPoint(x: 15, y: 17))
            ctx.addLine(to: CGPoint(x: 12, y: 14))
            ctx.addLine(to: CGPoint(x: 11, y: 17))
            ctx.closePath()
            ctx.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = AppLanguage.displayName
        return image
    }
}
