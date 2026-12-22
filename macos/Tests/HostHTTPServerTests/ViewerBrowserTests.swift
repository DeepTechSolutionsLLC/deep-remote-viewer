import AppKit
import XCTest
@testable import DeepRemoteViewer

final class ViewerBrowserTests: XCTestCase {
    private let testURL = URL(string: "https://peer.tailnet.ts.net:7443")!
    private let safari = URL(fileURLWithPath: "/Applications/Safari.app")
    private let chrome = ViewerBrowser(id: "com.google.Chrome", name: "Chrome",
                                       appURL: URL(fileURLWithPath: "/Applications/Google Chrome.app"))
    private let suite = "ViewerBrowserTests." + UUID().uuidString
    private var preferences: ViewerPreferences { ViewerPreferences(defaults: UserDefaults(suiteName: suite)!) }

    override func tearDown() {
        preferences.defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testSystemDefaultFollowsHandlerEvenWithChromiumInstalled() {
        XCTAssertEqual(preferences.target(for: testURL, installed: { [chrome] }, systemDefault: {
            XCTAssertEqual($0, testURL)
            return safari
        }), safari)
        XCTAssertEqual(preferences.target(for: testURL, systemDefault: { _ in chrome.appURL }), chrome.appURL)
        XCTAssertNil(preferences.target(for: testURL, installed: { [chrome] }, systemDefault: { _ in nil }))
    }

    @MainActor
    func testBrowserAndReusePersistAcrossModelsAndReturnToSystemDefault() {
        let settings = SettingsModel(preferences: preferences)
        XCTAssertTrue(settings.reuseWindow)
        settings.browserID = chrome.id
        settings.reuseWindow = false
        let reopened = SettingsModel(preferences: preferences)
        XCTAssertEqual(reopened.browserID, chrome.id)
        XCTAssertFalse(reopened.reuseWindow)
        XCTAssertEqual(preferences.target(for: testURL, installed: { [chrome] }, systemDefault: { _ in safari }), chrome.appURL)
        reopened.browserID = nil
        XCTAssertEqual(preferences.target(for: testURL, systemDefault: { _ in safari }), safari)
    }

    @MainActor
    func testHubAndSettingsShareBrowserSelection() throws {
        _ = NSApplication.shared
        let model = SettingsModel(preferences: preferences)
        let hub = HubViewModel(host: HostController(), settings: model, onSyncTailnet: { $0() },
                               onOpenPeer: { _ in XCTFail() }, onPeersUpdated: { _ in }, readRecent: { [:] })
        let controller = HubViewController(model: hub)
        _ = controller.view
        let popup = controller.browserPopup
        XCTAssertEqual(popup.indexOfSelectedItem, 0)
        model.browserID = "example.uninstalled.browser"
        XCTAssertEqual(popup.selectedItem?.representedObject as? String, model.browserID)
        popup.selectItem(at: 0)
        XCTAssertTrue(popup.sendAction(popup.action, to: popup.target))
        XCTAssertNil(preferences.browserID)
        let browser = try XCTUnwrap(model.browsers.first)
        popup.selectItem(at: 1)
        XCTAssertTrue(popup.sendAction(popup.action, to: popup.target))
        XCTAssertEqual(model.browserID, browser.id)
        XCTAssertEqual(preferences.browserID, browser.id)
        XCTAssertEqual(popup.selectedItem?.representedObject as? String, browser.id)
    }

    func testMissingSelectionDoesNotSendLinkToAnotherBrowserOrForgetChoice() {
        preferences.browserID = chrome.id
        XCTAssertNil(preferences.target(for: testURL, installed: { [] }, systemDefault: { _ in safari }))
        XCTAssertEqual(preferences.browserID, chrome.id)
        XCTAssertEqual(preferences.target(for: testURL, installed: { [chrome] }), chrome.appURL)
    }

    func testChromiumAppModeSupport() {
        for id in ["com.google.Chrome.beta", "com.microsoft.edgemac", "com.brave.Browser.nightly",
                   "org.chromium.Chromium", "NET.IMPUT.HELIUM", "com.vivaldi.Vivaldi.snapshot"] {
            XCTAssertTrue(AppDelegate.isRecognizedChromiumAppModeBundleID(id))
        }
        for id in ["com.apple.Safari", "org.mozilla.firefox", "company.thebrowser.Browser"] {
            XCTAssertFalse(AppDelegate.isRecognizedChromiumAppModeBundleID(id))
        }
    }
}
