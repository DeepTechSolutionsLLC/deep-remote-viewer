import AppKit
import ServiceManagement
import XCTest

@testable import DeepRemoteViewer

@MainActor
final class HubWorkspaceTests: XCTestCase {
    private func makeWorkspace(open: @escaping (DesktopPeer) -> Void = { _ in XCTFail("Unexpected connection") })
        -> HubWorkspace
    {
        _ = NSApplication.shared
        let model = HubViewModel(
            host: HostController(), onSyncTailnet: { $0() }, onOpenPeer: open,
            onPeersUpdated: { _ in }, readRecent: { [:] })
        let workspace = HubWorkspace(model: model)
        model.onChange = { [weak workspace] in workspace?.update($0) }
        return workspace
    }

    func testCardsActOnLatestPeerByIDAndNeverRedirectDelayedActions() {
        var opened: [DesktopPeer] = []
        let workspace = makeWorkspace { opened.append($0) }
        let first = DesktopPeer(id: "a", name: "Mac", available: true, url: URL(string: "https://a.example"))
        var second = DesktopPeer(id: "b", name: "Mac", available: true, url: URL(string: "https://b.example"))
        let hub = workspace.model
        hub.peers = [first, second]
        workspace.connect(first.id)
        second.url = URL(string: "https://new.example")
        hub.peers = [second, first]
        workspace.connect(second.id)
        XCTAssertEqual(opened, [first, second])

        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        hub.peers = [first]
        workspace.copy(second.id, to: pasteboard)
        workspace.connect(second.id)
        XCTAssertNil(pasteboard.string(forType: .string))
        XCTAssertEqual(opened, [first, second])
        hub.peers = []
        workspace.connect(first.id)
        XCTAssertEqual(opened, [first, second])
    }

    func testPollingKeepsPageAndViewingChangesKeepCurrentServiceStatus() {
        let workspace = makeWorkspace()
        let hub = workspace.model
        hub.peers = [DesktopPeer(id: "a", name: "Mac", available: true, unlockStatus: .pending)]
        XCTAssertEqual(workspace.page, .devices)
        hub.setPeerViewing(id: "a", viewing: true)
        XCTAssertEqual(workspace.state.peers.first?.viewing, true)
        XCTAssertEqual(workspace.state.peers.first?.unlockStatus, .pending)
        workspace.showSettings(.unlock)
        hub.peers = [DesktopPeer(id: "a", name: "Mac", available: false, unlockStatus: .enabled)]
        XCTAssertEqual(workspace.page, .settings)
        XCTAssertEqual(workspace.state.peers.first?.unlockStatus, .unknown)
        workspace.connect("a")
        hub.peers = [DesktopPeer(id: "a", name: "Mac", available: true)]
        workspace.wake("a")
        XCTAssertTrue(hub.wakingPeerIDs.isEmpty)
    }

    func testCompactSharingBoundary() {
        XCTAssertTrue(HubShell.compact(width: HubTheme.minWidth))
        XCTAssertTrue(HubShell.compact(width: 540))
        XCTAssertFalse(HubShell.compact(width: 541))
        XCTAssertFalse(HubShell.compact(width: HubTheme.windowWidth))
    }

    func testCopyOnAnyCardFollowsReorderingWithoutConnecting() {
        let workspace = makeWorkspace()
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let first = DesktopPeer(id: "a", name: "Mac", available: true, url: URL(string: "https://a.example"))
        let second = DesktopPeer(id: "b", name: "Mac", available: true, url: URL(string: "https://b.example"))
        workspace.model.peers = [first, second]
        workspace.copy(second.id, to: pasteboard)
        XCTAssertEqual(workspace.state.copiedPeerID, second.id)
        XCTAssertEqual(pasteboard.string(forType: .string), second.url?.absoluteString)
        workspace.model.peers.reverse()
        workspace.copy(first.id, to: pasteboard)
        XCTAssertEqual(workspace.state.copiedPeerID, first.id)
        XCTAssertEqual(pasteboard.string(forType: .string), first.url?.absoluteString)
    }

    func testSharePanelDoesNotKeepStaleCodesAfterPermissionOrNetworkFailure() {
        let workspace = makeWorkspace()
        let hub = workspace.model
        // HubViewModel initializes from the real Mac's permissions and network.
        hub.screenRecording = false
        hub.accessibility = false
        hub.networkError = nil
        hub.directError = nil
        hub.remoteURL = "https://mac.example:7443"
        hub.directEnabled = true
        hub.directInterfaces = [DirectNetworkInterface(name: "en0", address: "192.168.1.2", label: "Wi-Fi")]
        hub.directToken = "0123456789abcdef0123456789abcdef"
        XCTAssertNil(workspace.qrImage)
        hub.screenRecording = true
        XCTAssertNil(workspace.qrImage)
        hub.accessibility = true
        let image = workspace.qrImage
        XCTAssertNotNil(image)
        let direct = hub.shareTab == .direct
        XCTAssertEqual(workspace.state.sharingQRURL, direct ? hub.directQRURL : hub.remoteURL)
        hub.peers = [DesktopPeer(id: "b", name: "New Mac", available: true)]
        XCTAssertTrue(workspace.qrImage === image)
        if direct { hub.directError = "Port unavailable" } else { hub.networkError = "Offline" }
        XCTAssertNil(workspace.qrImage)
        hub.directError = nil
        hub.networkError = nil
        XCTAssertNotNil(workspace.qrImage)
        hub.screenRecording = false
        XCTAssertNil(workspace.qrImage)
    }

    func testServiceRegistrationMapping() {
        XCTAssertEqual(PrivilegedDaemonService.reportedStatus(serviceStatus: .enabled), .enabled)
        XCTAssertEqual(PrivilegedDaemonService.reportedStatus(serviceStatus: .notRegistered), .disabled)
        XCTAssertEqual(PrivilegedDaemonService.reportedStatus(serviceStatus: .requiresApproval), .pending)
        XCTAssertEqual(PrivilegedDaemonService.reportedStatus(serviceStatus: .notFound), .unknown)
    }

    func testDiscoveryDoesNotExposeRegistrationToDirectClients() async throws {
        let host = HostController()
        for direct in [true, false] {
            let request = HostRequest(
                method: "GET", path: "/api/device", body: Data(), local: false,
                direct: direct, directToken: nil, clientIP: "100.64.0.2", hostHeader: "peer.example:7443")
            let response = await host.handle(request)
            let payload = try JSONObject.decode(response.body)
            XCTAssertEqual(payload["service"] as? String, "tailremote")
            if direct {
                XCTAssertNil(payload["remoteUnlockStatus"])
            } else {
                let raw = try XCTUnwrap(payload["remoteUnlockStatus"] as? String)
                XCTAssertNotNil(PeerUnlockStatus(rawValue: raw))
            }
        }
    }

    func testDiscoveryAcceptsOlderAndUnrecognizedPeerResponses() throws {
        let node = try XCTUnwrap(
            TSAccess.Node(dictionary: ["ID": "a", "DNSName": "mac.example", "OS": "macOS", "Online": true]))
        let url = try XCTUnwrap(URL(string: "https://mac.example:7443"))
        let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        let cases: [(Any?, PeerUnlockStatus)] = [
            (nil, .unknown), (true, .unknown), ("future", .unknown),
            ("enabled", .enabled), ("disabled", .disabled), ("pending", .pending),
        ]
        for (value, expected) in cases {
            var payload: [String: Any] = ["name": "Mac", "service": "tailremote"]
            payload["remoteUnlockStatus"] = value
            let data = try JSONSerialization.data(withJSONObject: payload)
            let peer = try XCTUnwrap(
                PeerDiscovery.parseOnlinePeer(
                    data: data, response: response, node: node,
                    url: url, cached: nil, latencyMs: 42))
            XCTAssertEqual(peer.unlockStatus, expected)
            XCTAssertEqual(peer.routeLabel, "Tailscale")
        }
    }
}
