import AppKit
import ServiceManagement
import XCTest
@testable import DeepRemoteViewer

@MainActor
final class SettingsTests: XCTestCase {
    func testAppearancePersistsAndSystemRemovesTheOverride() throws {
        let app = NSApplication.shared
        let original = app.appearance
        let suite = "SettingsTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer {
            app.appearance = original
            defaults.removePersistentDomain(forName: suite)
        }
        let preferences = ViewerPreferences(defaults: defaults)
        XCTAssertEqual(preferences.appearance, .system)
        defaults.set("unsupported", forKey: "AppAppearance")
        let model = SettingsModel(preferences: preferences)
        XCTAssertEqual(model.appearance, .system)
        model.appearance = .dark
        XCTAssertEqual(app.appearance?.name, .darkAqua)
        XCTAssertEqual(SettingsModel(preferences: preferences).appearance, .dark)
        model.appearance = .light
        XCTAssertEqual(app.appearance?.name, .aqua)
        XCTAssertEqual(SettingsModel(preferences: preferences).appearance, .light)
        model.appearance = .system
        XCTAssertNil(app.appearance)
        XCTAssertEqual(SettingsModel(preferences: preferences).appearance, .system)
    }

    func testMainSwitchOnlyRequestsLocalChangesAndRechecksBeforeConfirmation() throws {
        var status: SMAppService.Status = .notRegistered
        var requests: [Bool] = []
        let model = SettingsModel(bundled: true, readStatus: { status }, changeService: { enable in
            requests.append(enable)
            status = enable ? .requiresApproval : .notRegistered
        })
        // Cancelling the alert leaves the real registration untouched.
        XCTAssertEqual(model.requestedUnlockAction(enabled: true), .install)
        XCTAssertEqual(model.unlockStatus, .notRegistered)
        XCTAssertNil(model.requestedUnlockAction(enabled: false))
        XCTAssertTrue(requests.isEmpty)
        let install = try XCTUnwrap(model.requestedUnlockAction(enabled: true))
        model.confirm(install)
        XCTAssertEqual(requests, [true])
        XCTAssertEqual(model.unlockStatus, .requiresApproval)
        XCTAssertNil(model.requestedUnlockAction(enabled: true))
        status = .enabled
        let remove = try XCTUnwrap(model.requestedUnlockAction(enabled: false))
        XCTAssertEqual(remove, .remove)
        XCTAssertEqual(model.unlockStatus, .enabled)
        XCTAssertEqual(requests, [true])
        status = .notRegistered
        model.confirm(remove)
        XCTAssertEqual(requests, [true])
        status = .enabled
        model.confirm(try XCTUnwrap(model.requestedUnlockAction(enabled: false)))
        XCTAssertEqual(requests, [true, false])
        XCTAssertEqual(model.unlockStatus, .notRegistered)
    }

    func testMainSwitchUnavailableWithoutBundledService() {
        let model = SettingsModel(bundled: false, readStatus: { .notFound },
                                  changeService: { _ in XCTFail("Unexpected service change") })
        XCTAssertNil(model.requestedUnlockAction(enabled: true))
        XCTAssertNil(model.requestedUnlockAction(enabled: false))
    }

    func testServiceRequiresConfirmationThenTracksApprovalAndRemoval() {
        var status: SMAppService.Status = .notRegistered
        var requests: [Bool] = []
        let model = SettingsModel(readStatus: { status }, changeService: { enabled in
            requests.append(enabled)
            status = enabled ? .requiresApproval : .notRegistered
        })
        model.page = .unlock
        XCTAssertEqual(model.unlockAction, .install)
        XCTAssertTrue(requests.isEmpty)
        model.confirm(.install)
        XCTAssertEqual(model.unlockStatusKey, "unlock.pending")
        XCTAssertEqual(model.unlockAction, .remove)
        status = .enabled
        model.refreshServices()
        XCTAssertEqual(model.unlockStatusKey, "unlock.installed")
        model.confirm(.remove)
        XCTAssertEqual(requests, [true, false])
        XCTAssertEqual(model.unlockStatusKey, "unlock.absent")
    }

    func testStaleConfirmationAndUnavailableServiceNeverRegister() {
        var status: SMAppService.Status = .notRegistered
        let model = SettingsModel(bundled: false, readStatus: { status }, changeService: { _ in XCTFail("Unexpected service change") })
        status = .enabled
        model.confirm(.install)
        status = .notFound
        model.confirm(.remove)
        XCTAssertNil(model.unlockAction)
        XCTAssertEqual(model.unlockStatusKey, "unlock.unavailable")
    }

    func testBundledDaemonCanRegisterEvenWhenServiceLookupFails() {
        var status: SMAppService.Status = .notFound
        let model = SettingsModel(bundled: true, readStatus: { status }, changeService: { install in
            XCTAssertTrue(install)
            status = .requiresApproval
        })
        XCTAssertEqual(model.unlockStatusKey, "unlock.notFound")
        XCTAssertEqual(model.unlockAction, .install)
        model.confirm(.install)
        XCTAssertEqual(model.unlockStatus, .requiresApproval)
    }

    func testFailedInstallAndRemovalReflectActualStatus() {
        var status: SMAppService.Status = .notRegistered
        let model = SettingsModel(readStatus: { status }, changeService: { _ in throw CocoaError(.userCancelled) })
        model.confirm(.install)
        XCTAssertNotNil(model.unlockError)
        XCTAssertEqual(model.unlockStatus, .notRegistered)
        status = .enabled
        model.refreshServices()
        XCTAssertNil(model.unlockError)
        model.confirm(.remove)
        XCTAssertNotNil(model.unlockError)
        XCTAssertEqual(model.unlockStatus, .enabled)
    }

    func testCopyActionUsesUpdatedPeerWithoutConnectingOrTouchingSystemClipboard() {
        _ = NSApplication.shared
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let hub = HubViewModel(host: HostController(), onSyncTailnet: { $0() }, onOpenPeer: { _ in XCTFail() },
                               onPeersUpdated: { _ in }, readRecent: { [:] })
        let initial = DesktopPeer(id: "mac", name: "Mac", available: false)
        let controller = HubViewController(model: hub)
        _ = controller.view
        hub.peers = [initial]
        controller.workspace.copy(initial.id, to: pasteboard)
        XCTAssertNil(hub.copiedPeerID)
        let updated = DesktopPeer(id: "mac", name: "Mac", available: true, url: URL(string: "https://mac.example:7443"))
        hub.peers = [updated]
        controller.workspace.copy(updated.id, to: pasteboard)
        XCTAssertEqual(pasteboard.string(forType: .string), updated.url?.absoluteString)
        XCTAssertEqual(hub.copiedPeerID, updated.id)
    }

    func testSettingsStringsExistInEverySupportedLanguage() throws {
        let english = try XCTUnwrap(AppLanguage.strings["en"])
        let newKeys = english.keys.filter { $0.hasPrefix("settings.") || $0.hasPrefix("unlock.") || $0.hasPrefix("browser.") || $0.hasPrefix("hub.") }
        XCTAssertTrue(newKeys.contains("unlock.install"))
        for (language, table) in AppLanguage.strings {
            for key in newKeys {
                XCTAssertFalse(table[key, default: ""].isEmpty, "\(language) missing \(key)")
            }
        }
    }

    func testMenuOpensSettingsInsideReusableHubWindow() throws {
        _ = NSApplication.shared
        let delegate = AppDelegate()
        let menu = NSMenu()
        delegate.menuNeedsUpdate(menu)
        let index = try XCTUnwrap(menu.items.firstIndex { $0.keyEquivalent == "," })
        menu.performActionForItem(at: index)
        let controller = try XCTUnwrap(delegate.mainWindow)
        let window = try XCTUnwrap(controller.window)
        defer { window.close() }
        let vc = try XCTUnwrap(window.contentViewController as? HubViewController)
        XCTAssertEqual(vc.workspace.page, .settings)
        XCTAssertTrue(window.styleMask.contains(.resizable))
        for page in SettingsPage.allCases {
            controller.showSettings(page)
            window.setContentSize(page == .general ? NSSize(width: 800, height: 520) : window.contentMinSize)
            window.layoutIfNeeded()
            XCTAssertTrue(window === controller.window)
            XCTAssertEqual(controller.model.settings.page, page)
            XCTAssertTrue(window.isVisible)
        }
    }
}
