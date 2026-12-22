import Foundation
import XCTest
@testable import DeepRemoteViewer

final class AppIdentityTests: XCTestCase {
    func testProductionRemainsStableAndDevelopmentIsIndependent() {
        let prod = AppIdentity.production
        let dev = AppIdentity.development
        XCTAssertEqual(prod.bundleID, "solutions.deeptech.remoteviewer")
        XCTAssertEqual(dev.bundleID, prod.bundleID + ".dev")
        XCTAssertEqual(dev.daemonID, "solutions.deeptech.remoteviewer.dev.daemon")
        XCTAssertEqual(prod.socketDirectory, "/var/run/deep-remote-viewer")
        XCTAssertNotEqual(dev.socketDirectory, prod.socketDirectory)
        XCTAssertNotEqual(dev.cookieName, prod.cookieName)
        XCTAssertNotEqual(dev.clipboardDirectory, prod.clipboardDirectory)
        XCTAssertEqual(prod.cookieName, "drv_direct")
        let root = URL(fileURLWithPath: "/tmp", isDirectory: true)
        XCTAssertEqual(prod.settingsURL(in: root).path, "/tmp/Deep Remote Viewer/settings.json")
        XCTAssertEqual(dev.settingsURL(in: root).path, "/tmp/Deep Remote Viewer Dev/settings.json")
        XCTAssertEqual(InstalledAppBundle.expectedBundleIdentifier, prod.bundleID)
        XCTAssertEqual([Int(prod.localPort), prod.remotePort, Int(prod.directPort)], [17581, 7443, 7444])
        XCTAssertEqual([Int(dev.localPort), dev.remotePort, Int(dev.directPort)], [17582, 7445, 7446])
        for channel in [prod, dev] {
            XCTAssertFalse(AppIdentity.allowsDirectPort(Int(channel.localPort)))
            XCTAssertFalse(AppIdentity.allowsDirectPort(channel.remotePort))
            XCTAssertTrue(AppIdentity.allowsDirectPort(Int(channel.directPort)))
        }
    }

    func testServeRoutesCoexistButCannotTargetTheOtherHost() throws {
        let prod = AppIdentity.production
        let dev = AppIdentity.development
        func route(_ port: UInt16) -> [String: Any] {
            ["Handlers": ["/": ["Proxy": "http://127.0.0.1:\(port)"]]]
        }
        let existing: [String: Any] = [
            "TCP": ["7443": ["HTTPS": true], "7445": ["HTTPS": true]],
            "Web": ["mac.ts.net:7443": route(prod.localPort), "mac.ts.net:7445": route(dev.localPort)]
        ]
        for channel in [prod, dev] {
            let authority = "mac.ts.net:\(channel.remotePort)"
            XCTAssertEqual(try TSAccess.evaluateServeConfig(existing, authority: authority,
                remotePort: channel.remotePort, localPort: channel.localPort), .alreadyConfigured)
            XCTAssertThrowsError(try TSAccess.evaluateServeConfig(existing, authority: authority,
                remotePort: channel.remotePort, localPort: channel.isDev ? prod.localPort : dev.localPort))
        }
    }
}
