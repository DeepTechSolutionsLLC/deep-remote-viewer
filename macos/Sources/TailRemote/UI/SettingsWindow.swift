import AppKit
import ServiceManagement
import SwiftUI

enum SettingsPage: String, CaseIterable {
    case general, unlock, browser

    var symbol: String {
        switch self {
        case .general: return "gearshape"
        case .unlock: return "lock.open"
        case .browser: return "globe"
        }
    }
}

enum UnlockAction: String, Identifiable {
    case install, remove
    var id: Self { self }

    init?(status: SMAppService.Status, bundled: Bool) {
        switch status {
        case .notRegistered: self = .install
        case .notFound where bundled: self = .install
        case .enabled, .requiresApproval: self = .remove
        default: return nil
        }
    }
}

@MainActor
final class SettingsModel: ObservableObject {
    @Published var appearance: AppAppearance {
        didSet {
            preferences.appearance = appearance
            NSApp.appearance = appearance.appKitAppearance
        }
    }
    @Published var page: SettingsPage = .general
    @Published private(set) var browsers: [ViewerBrowser] = []
    @Published var browserID: String? {
        didSet { preferences.browserID = browserID }
    }
    @Published var reuseWindow: Bool {
        didSet { preferences.reuseWindow = reuseWindow }
    }
    @Published private(set) var loginStatus: SMAppService.Status = .notRegistered
    @Published private(set) var unlockStatus: SMAppService.Status = .notRegistered
    @Published private(set) var unlockError: String?
    @Published private(set) var loginError: String?
    @Published private(set) var changingLogin = false
    private let bundled: Bool
    private let preferences: ViewerPreferences
    private let readStatus: () -> SMAppService.Status
    private let changeService: (Bool) throws -> Void

    init(
        preferences: ViewerPreferences = ViewerPreferences(),
        bundled: Bool? = nil,
        readStatus: @escaping @MainActor () -> SMAppService.Status = { PrivilegedDaemonService.service.status },
        changeService: @escaping @MainActor (Bool) throws -> Void = { try PrivilegedDaemonService.setEnabled($0) }
    ) {
        let plist = Bundle.main.bundleURL.appendingPathComponent("Contents/Library/LaunchDaemons")
            .appendingPathComponent(PrivilegedDaemonService.plistName)
        self.bundled = bundled ?? FileManager.default.fileExists(atPath: plist.path)
        self.preferences = preferences
        self.readStatus = readStatus
        self.changeService = changeService
        appearance = preferences.appearance
        browserID = preferences.browserID
        reuseWindow = preferences.reuseWindow
        refresh()
    }

    func refresh() {
        let found = ViewerBrowser.installed()
        if browsers != found { browsers = found }
        refreshServices()
    }

    func refreshServices() {
        let login = SMAppService.mainApp.status
        if loginStatus != login { loginStatus = login }
        let status = readStatus()
        if unlockStatus != status {
            unlockStatus = status
            unlockError = nil
        }
    }

    var unlockAction: UnlockAction? {
        UnlockAction(status: unlockStatus, bundled: bundled)
    }

    var unlockStatusKey: String {
        switch unlockStatus {
        case .enabled: return "unlock.installed"
        case .requiresApproval: return "unlock.pending"
        case .notRegistered: return "unlock.absent"
        case .notFound where bundled: return "unlock.notFound"
        default: return "unlock.unavailable"
        }
    }

    // The switch reflects registration. Asking for a change never installs the service.
    func requestedUnlockAction(enabled: Bool) -> UnlockAction? {
        refreshServices()
        let requested: UnlockAction = enabled ? .install : .remove
        return unlockAction == requested ? requested : nil
    }

    func confirm(_ action: UnlockAction) {
        // The user may have changed Login Items while the confirmation was visible.
        refreshServices()
        guard unlockAction == action else { return }
        unlockError = nil
        do {
            try changeService(action == .install)
        } catch {
            unlockError = error.localizedDescription
        }
        refreshServices()
    }

    func setLogin(_ enabled: Bool) {
        guard !changingLogin else { return }
        changingLogin = true
        loginError = nil
        Task {
            defer {
                refreshServices()
                changingLogin = false
            }
            do {
                if enabled { try SMAppService.mainApp.register() } else { try await SMAppService.mainApp.unregister() }
            } catch {
                loginError = error.localizedDescription
            }
        }
    }
}

@MainActor
struct SettingsView: View {
    @ObservedObject var model: SettingsModel
    @State private var confirmation: UnlockAction?

    private func t(_ key: String) -> String { AppLanguage.t(key) }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.width < 620
            let layout = compact ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
            layout {
                if compact {
                    Picker(t("settings.title"), selection: $model.page) {
                        ForEach(SettingsPage.allCases, id: \.self) { page in
                            Text(title(page)).tag(page)
                        }
                    }.padding(12)
                } else {
                    List(selection: $model.page) {
                        Section(t("settings.mac")) {
                            pageRow(.general)
                            pageRow(.unlock)
                        }
                        Section(t("settings.viewer")) {
                            pageRow(.browser)
                        }
                    }
                    .listStyle(.sidebar)
                    .scrollContentBackground(.hidden)
                    .background(Color.primary.opacity(0.035))
                    .frame(width: 190)
                }
                Divider()
                VStack(alignment: .leading, spacing: 0) {
                    Text(title(model.page)).font(.system(size: 23, weight: .semibold))
                        .padding(.horizontal, 22).padding(.top, 20)
                    Form {
                        switch model.page {
                        case .general:
                            LabeledContent(t("settings.appearance")) {
                                Picker(t("settings.appearance"), selection: $model.appearance) {
                                    ForEach(AppAppearance.allCases, id: \.self) { appearance in
                                        Text(t("settings." + appearance.rawValue)).tag(appearance)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(maxWidth: 260)
                            }
                            Toggle(
                                t("footer.launchAtLogin"),
                                isOn: Binding(
                                    get: { model.loginStatus == .enabled },
                                    set: { model.setLogin($0) }
                                )
                            ).disabled(model.changingLogin || model.loginStatus == .requiresApproval)
                            if model.loginStatus == .requiresApproval { approvalButton }
                            if let error = model.loginError { Text(error).foregroundStyle(.red) }
                        case .unlock:
                            Section {
                                Label(
                                    t(model.unlockStatusKey),
                                    systemImage: model.unlockStatus == .enabled
                                        ? "checkmark.circle" : "lock")
                                Text(t(model.unlockAction == .install ? "unlock.detail" : "footer.remoteUnlockHelp"))
                                    .foregroundStyle(.secondary)
                                if model.unlockStatus == .requiresApproval { approvalButton }
                                if let action = model.unlockAction {
                                    Button(t("unlock." + action.rawValue) + "…") { confirmation = action }
                                }
                                if let error = model.unlockError { Text(error).foregroundStyle(.red) }
                            }
                        case .browser:
                            Section {
                                Picker(t("browser.open"), selection: $model.browserID) {
                                    Text(t("browser.system")).tag(String?.none)
                                    if let id = model.browserID, !model.browsers.contains(where: { $0.id == id }) {
                                        Text(t("browser.missing") + " · " + id).tag(Optional(id)).disabled(true)
                                    }
                                    ForEach(model.browsers) { browser in
                                        Text(browser.name).tag(Optional(browser.id))
                                    }
                                }
                                Toggle(t("browser.reuse"), isOn: $model.reuseWindow)
                            } footer: {
                                Text(t("browser.detail"))
                            }
                        }
                    }
                    .formStyle(.grouped)
                    .scrollContentBackground(.hidden)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .unlockConfirmation($confirmation, model: model)
    }

    private func title(_ page: SettingsPage) -> String {
        t(page == .unlock ? "footer.remoteUnlock" : "settings." + page.rawValue)
    }

    private func pageRow(_ page: SettingsPage) -> some View {
        Label(
            title(page),
            systemImage: page.symbol
        ).tag(page)
    }

    private var approvalButton: some View {
        Button(t("unlock.approve")) { SMAppService.openSystemSettingsLoginItems() }
    }
}

extension View {
    @MainActor
    func unlockConfirmation(_ confirmation: Binding<UnlockAction?>, model: SettingsModel) -> some View {
        alert(item: confirmation) { action in
            let title = Text(AppLanguage.t("unlock." + action.rawValue))
            let confirm = { model.confirm(action) }
            return Alert(
                title: title, message: Text(AppLanguage.t(action == .install ? "unlock.detail" : "unlock.removeDetail")),
                primaryButton: action == .install
                    ? .default(title, action: confirm) : .destructive(title, action: confirm),
                secondaryButton: .cancel(Text(AppLanguage.t("settings.cancel"))))
        }
    }
}
