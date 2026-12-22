import AppKit
import Combine
import SwiftUI

// MARK: - HubViewController

@MainActor
final class HubViewController: NSViewController {
    let model: HubViewModel
    let workspace: HubWorkspace

    let rootView = ThemedView(
        frame: NSRect(x: 0, y: 0, width: HubTheme.windowWidth, height: HubTheme.initialHeight),
        translatesMask: true,
        style: .windowBackground
    )

    let navigationButton = NSButton(title: "", target: nil, action: nil)
    let networkPopup = NSPopUpButton()
    let statusLabel = HubTheme.makeLabel("", size: 12, weight: .medium)
    var permissionsBanner: PermissionsBanner!
    let tailscaleCard = TailscaleShareCard()
    let directCard = DirectShareCard()

    // Devices section
    let emptyCard = HubTheme.makeCard(cornerRadius: 14, hasShadow: false)
    private let emptyIconView = NSImageView()
    private let emptyTitleLabel = HubTheme.makeLabel("", size: 14, weight: .semibold, singleLine: true)
    private let emptySubtitleLabel = HubTheme.makeLabel("", size: 12.5, color: .secondaryLabelColor, singleLine: false)
    private let emptyAICopyButton = ModernButton(variant: .secondary, compact: true, title: AppLanguage.shared.t("ai.copy"))
    private let footerUpdateBox = NSView()
    private(set) var currentFooterUpdateView: NSView?
    private var lastFooterUpdaterState: AppUpdater.State?
    private var lastFooterLanguageCode: String?
    private var lastFooterAppVersion: String?
    let browserPopup = NSPopUpButton()
    private var subscriptions = Set<AnyCancellable>()

    private var observers: [NSObjectProtocol] = []
    private var renderedState: HubState?

    init(model: HubViewModel) {
        self.model = model
        self.workspace = HubWorkspace(model: model)
        super.init(nibName: nil, bundle: nil)
    }

    required convenience init?(coder: NSCoder) { fatalError() }

    deinit {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    override func loadView() {
        self.view = rootView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildHierarchy()
        bindCallbacks()
        render(model.makeState(), force: true)
    }

    private func buildHierarchy() {
        rootView.onRefreshShortcut = { [weak self] in
            guard let self else { return }
            self.model.refreshPeers()
        }

        rootView.onSettingsShortcut = { [weak self] in self?.workspace.showSettings() }
        let header = NSView()
        header.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(header)
        let title = HubTheme.makeLabel(AppLanguage.displayName, size: 14, weight: .semibold)
        header.addSubview(title)
        title.pinCenter(in: header)
        navigationButton.translatesAutoresizingMaskIntoConstraints = false
        navigationButton.target = self
        navigationButton.action = #selector(navigate)
        navigationButton.bezelStyle = .rounded
        navigationButton.imagePosition = .imageLeading
        navigationButton.lineBreakMode = .byTruncatingTail
        navigationButton.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        header.addSubview(navigationButton)
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: rootView.topAnchor),
            header.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: HubTheme.titlebarHeight),
            navigationButton.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            navigationButton.leadingAnchor.constraint(greaterThanOrEqualTo: title.trailingAnchor, constant: 8),
            navigationButton.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16)
        ])

        footerUpdateBox.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(footerUpdateBox)
        NSLayoutConstraint.activate([
            footerUpdateBox.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 84),
            footerUpdateBox.centerYAnchor.constraint(equalTo: header.centerYAnchor)
        ])

        networkPopup.addItems(withTitles: ["Tailscale", "LAN / VPN"])
        networkPopup.target = self
        networkPopup.action = #selector(selectNetwork)
        permissionsBanner = PermissionsBanner { [weak self] kind in self?.model.requestPermission(kind) }
        browserPopup.controlSize = .regular
        browserPopup.target = self
        browserPopup.action = #selector(selectBrowser)
        browserPopup.widthAnchor.constraint(lessThanOrEqualToConstant: 250).isActive = true
        emptyIconView.translatesAutoresizingMaskIntoConstraints = false
        emptyIconView.contentTintColor = .secondaryLabelColor
        emptyIconView.setContentHuggingPriority(.required, for: .horizontal)
        emptyIconView.setContentCompressionResistancePriority(.required, for: .horizontal)
        emptySubtitleLabel.preferredMaxLayoutWidth = 380
        emptyAICopyButton.isHidden = true
        emptyAICopyButton.onClick = { [weak self] in self?.model.copyTroubleshootingForAI(.discovery) }
        let emptyTextStack = HubTheme.makeStack([emptyTitleLabel, emptySubtitleLabel, emptyAICopyButton], orientation: .vertical, alignment: .leading, spacing: 6)
        let emptyRow = HubTheme.makeStack([emptyIconView, emptyTextStack], orientation: .horizontal, alignment: .centerY, spacing: 14)
        emptyCard.addSubview(emptyRow)
        emptyRow.pinEdges(to: emptyCard, inset: 16)

        footerUpdateBox.pinSize(height: 24)
        let shell = HubShell(workspace: workspace, permissions: permissionsBanner.view, status: statusLabel,
                             networkPopup: networkPopup, tailscale: tailscaleCard.view, direct: directCard.view,
                             empty: emptyCard, browserPopup: browserPopup)
        let content = NSHostingView(rootView: shell)
        content.sizingOptions = []
        content.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(content)
        content.pinEdges(to: rootView, top: HubTheme.titlebarHeight)
    }

    @objc private func navigate() {
        if workspace.page == .devices {
            workspace.showSettings()
        } else {
            workspace.page = .devices
        }
    }

    @objc private func selectNetwork() {
        model.shareTab = networkPopup.indexOfSelectedItem == 1 ? .direct : .tailscale
    }

    private func updateNavigation(_ page: HubWorkspace.Page) {
        let home = page == .devices
        navigationButton.title = AppLanguage.t(home ? "settings.title" : "devices.title")
        navigationButton.image = NSImage(systemSymbolName: home ? "gearshape" : "arrow.left", accessibilityDescription: nil)
        navigationButton.toolTip = navigationButton.title
        if !home { directCard.closePortPopover() }
    }

    private func bindCallbacks() {
        tailscaleCard.onCopyErrorForAI = { [weak self] in self?.model.copyTroubleshootingForAI(.tailscale) }

        directCard.onToggleEnabled = { [weak self] in self?.model.setDirectEnabled($0) }
        directCard.onSelectAddress = { [weak self] in self?.model.selectedDirectAddress = $0 }
        directCard.onCopyErrorForAI = { [weak self] in self?.model.copyTroubleshootingForAI(.direct) }
        directCard.onSetPort = { [weak self] port, done in
            guard let self else { done(nil); return }
            self.model.setDirectPort(port, completion: done)
        }

        workspace.$page.sink { [weak self] in self?.updateNavigation($0) }.store(in: &subscriptions)
        model.settings.$browsers.combineLatest(model.settings.$browserID).sink { [weak self] browsers, id in
            self?.updateBrowserMenu(browsers, selected: id)
        }.store(in: &subscriptions)

        model.onChange = { [weak self] state in self?.render(state) }

        let langObs = NotificationCenter.default.addObserver(forName: AppLanguage.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.render(self.model.makeState())
            }
        }
        let updObs = NotificationCenter.default.addObserver(forName: AppUpdater.didChangeNotification, object: model.updater, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.render(self.model.makeState())
            }
        }
        observers = [langObs, updObs]
    }

    func render(_ state: HubState, force: Bool = false) {
        guard force || state != renderedState else { return }
        let previousLanguage = renderedState?.languageCode
        renderedState = state
        workspace.update(state)
        updateNavigation(workspace.page)

        let lang = AppLanguage.shared
        let permissionsReady = state.permissionsReady

        // Local sharing status
        let tsActive = state.remoteURL != nil && state.networkError == nil
        let dnActive = state.directEnabled && state.directError == nil
        networkPopup.selectItem(at: state.shareTab == .direct ? 1 : 0)
        networkPopup.setAccessibilityLabel(lang.t("share.title"))
        browserPopup.setAccessibilityLabel(lang.t("browser.open"))

        let online = tsActive || dnActive
        let ready = online && permissionsReady
        statusLabel.stringValue = !online
            ? lang.t("status.offline")
            : (!permissionsReady
                ? lang.t("status.setupNeeded")
                : (state.connections > 0
                    ? lang.t("status.connected", ["count": "\(state.connections)"])
                    : lang.t("status.ready")))
        statusLabel.textColor = ready ? .systemGreen : .systemOrange
        permissionsBanner.view.isHidden = permissionsReady
        if !permissionsReady || state.shareTab != .direct { directCard.closePortPopover() }
        if !permissionsReady {
            permissionsBanner.update(state: state, lang: lang)
        } else if state.shareTab == .tailscale {
            if state.sharingQRURL == nil { tailscaleCard.update(state: state, lang: lang) }
        } else {
            directCard.update(state: state, lang: lang)
        }

        // Devices section
        if let error = state.discoveryError, state.peers.isEmpty {
            emptyCard.isHidden = false
            let showAI = !AITroubleshoot.isSimpleTailscalePrerequisite(error)
            let tunRequired = error == TSAccess.AccessError.tunRequired.errorDescription
            emptyIconView.image = HubTheme.symbolImage("wifi.exclamationmark", size: 22, weight: .regular)
            emptyTitleLabel.stringValue = lang.t("devices.errorTitle")
            emptySubtitleLabel.stringValue = tunRequired
                ? lang.t("tailscale.tunRequired")
                : (showAI ? lang.t("ai.tailscaleFailed") : error)
            emptyAICopyButton.isHidden = !showAI
            if showAI {
                configureAICopyButton(emptyAICopyButton, copied: state.aiCopiedTarget == .discovery, lang: lang)
            }
        } else if state.peers.isEmpty {
            emptyCard.isHidden = false
            emptyIconView.image = HubTheme.symbolImage("laptopcomputer.and.iphone", size: 22, weight: .regular)
            emptyTitleLabel.stringValue = state.discovering ? lang.t("devices.looking") : lang.t("devices.emptyTitle")
            emptySubtitleLabel.stringValue = lang.t("devices.emptySub")
            emptyAICopyButton.isHidden = true
        } else {
            emptyCard.isHidden = true
        }

        updateFooterUpdaterControl(state: state, lang: lang)
        if force || previousLanguage != state.languageCode {
            updateBrowserMenu(model.settings.browsers, selected: model.settings.browserID)
        }
    }

    private func makeFooterHoverControl(hoverTint: NSColor, hoverAlpha: CGFloat) -> HubActionControl {
        let btn = HubActionControl()
        btn.wantsLayer = true
        btn.translatesAutoresizingMaskIntoConstraints = false
        btn.tracksHover = true
        btn.focusRingCornerRadius = 6
        btn.layer?.cornerRadius = 6
        btn.layer?.cornerCurve = .continuous
        btn.hoverFill = (hoverTint, 0, hoverAlpha)
        return btn
    }

    private func makeFooterIconButton(symbol: String, size: CGFloat, tint: NSColor, tooltip: String, a11y: String, onClick: @escaping () -> Void) -> NSView {
        let btn = makeFooterHoverControl(hoverTint: tint, hoverAlpha: 0.12)
        let icon = HubTheme.makeSymbolView(symbol, size: size, weight: .semibold, tint: tint)
        btn.addSubview(icon)
        btn.pinSize(width: 24, height: 22)
        icon.pinCenter(in: btn)
        btn.toolTip = tooltip
        btn.customAccessibilityLabel = a11y
        btn.onClick = onClick
        return btn
    }

    private func makeFooterSpinnerBox(tooltip: String) -> NSView {
        let box = NSView()
        box.translatesAutoresizingMaskIntoConstraints = false
        let sp = NSProgressIndicator()
        sp.style = .spinning
        sp.controlSize = .small
        sp.translatesAutoresizingMaskIntoConstraints = false
        sp.startAnimation(nil)
        box.addSubview(sp)
        box.toolTip = tooltip
        box.pinSize(width: 22, height: 22)
        sp.pinCenter(in: box)
        return box
    }

    private func updateFooterUpdaterControl(state: HubState, lang: AppLanguage) {
        if lastFooterUpdaterState == state.updaterState,
           lastFooterLanguageCode == state.languageCode,
           lastFooterAppVersion == state.appVersion,
           currentFooterUpdateView != nil {
            return
        }

        if case .downloading(let version, let progress) = state.updaterState,
           case .downloading = lastFooterUpdaterState,
           let ring = currentFooterUpdateView as? CustomDrawView {
            ring.content = .progressRing(progress)
            ring.toolTip = lang.t("update.downloading", ["version": version, "pct": "\(Int(progress * 100))"])
            lastFooterUpdaterState = state.updaterState
            lastFooterLanguageCode = state.languageCode
            lastFooterAppVersion = state.appVersion
            return
        }

        currentFooterUpdateView?.removeFromSuperview()
        let next: NSView

        let updater = model.updater
        switch state.updaterState {
        case .available(let release):
            let text = lang.t("menu.updateAvailable", ["version": release.version])
            next = makeFooterIconButton(symbol: "arrow.up.circle.fill", size: 16, tint: .controlAccentColor, tooltip: text, a11y: text) {
                updater.install(release: release)
            }
        case .downloading(let version, let progress):
            let ring = CustomDrawView(width: 23, height: 15, content: .progressRing(progress))
            ring.toolTip = lang.t("update.downloading", ["version": version, "pct": "\(Int(progress * 100))"])
            next = ring
        case .verifying:
            next = makeFooterSpinnerBox(tooltip: lang.t("update.verifying"))
        case .installing:
            next = makeFooterSpinnerBox(tooltip: lang.t("update.installing"))
        case .error(let message):
            let a11y = message.isEmpty ? lang.t("menu.checkUpdates") : message
            next = makeFooterIconButton(symbol: "exclamationmark.circle.fill", size: 15, tint: .systemOrange, tooltip: message, a11y: a11y) {
                updater.retryInstall()
            }
        case .idle, .checking:
            if AppIdentity.current.isDev {
                next = HubTheme.makeLabel("DRV Dev", size: 12, weight: .medium, monospaced: true, color: .secondaryLabelColor)
                break
            }
            let btn = makeFooterHoverControl(hoverTint: .labelColor, hoverAlpha: 0.06)
            let versionLabel = HubTheme.makeLabel("v\(state.appVersion)", size: 12, weight: .medium, monospaced: true, color: .secondaryLabelColor)
            versionLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
            let stack = HubTheme.makeStack([versionLabel], orientation: .horizontal, alignment: .centerY, spacing: 5)
            if case .checking = state.updaterState {
                let sp = NSProgressIndicator()
                sp.style = .spinning
                sp.controlSize = .mini
                sp.startAnimation(nil)
                stack.addArrangedSubview(sp)
            }
            btn.addSubview(stack)
            stack.pinEdges(to: btn, horizontal: 6, vertical: 2)
            btn.hoverLabel = versionLabel
            btn.toolTip = lang.t("menu.checkUpdates")
            btn.customAccessibilityLabel = "v\(state.appVersion), \(lang.t("menu.checkUpdates"))"
            btn.onClick = { updater.checkForUpdates(manual: true) }
            next = btn
        }

        footerUpdateBox.addSubview(next)
        NSLayoutConstraint.activate([
            next.leadingAnchor.constraint(equalTo: footerUpdateBox.leadingAnchor),
            next.trailingAnchor.constraint(equalTo: footerUpdateBox.trailingAnchor),
            next.centerYAnchor.constraint(equalTo: footerUpdateBox.centerYAnchor)
        ])
        currentFooterUpdateView = next
        lastFooterUpdaterState = state.updaterState
        lastFooterLanguageCode = state.languageCode
        lastFooterAppVersion = state.appVersion
    }

    private func updateBrowserMenu(_ browsers: [ViewerBrowser], selected: String?) {
        browserPopup.removeAllItems()
        browserPopup.addItem(withTitle: AppLanguage.t("browser.system"))
        for browser in browsers {
            let item = NSMenuItem(title: browser.name, action: nil, keyEquivalent: "")
            item.representedObject = browser.id
            browserPopup.menu?.addItem(item)
        }
        if let selected {
            if !browsers.contains(where: { $0.id == selected }) {
                browserPopup.addItem(withTitle: AppLanguage.t("browser.missing"))
                browserPopup.lastItem?.representedObject = selected
            }
            browserPopup.selectItem(at: browserPopup.indexOfItem(withRepresentedObject: selected))
        } else {
            browserPopup.selectItem(at: 0)
        }
    }

    @objc private func selectBrowser() {
        model.settings.browserID = browserPopup.selectedItem?.representedObject as? String
    }
}
