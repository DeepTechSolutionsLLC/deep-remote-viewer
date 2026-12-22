import Foundation

/// Keep production as the default for SwiftPM tests and unmodified release packages.
/// Only the packaged Dev build opts in. The identity cannot be changed by an environment variable.
enum AppIdentity: Sendable {
    case production, development

    #if DRV_DEV
    static let current = AppIdentity.development
    #else
    static let current = AppIdentity.production
    #endif

    var isDev: Bool { self == .development }
    var name: String { isDev ? "Deep Remote Viewer Dev" : "Deep Remote Viewer" }
    var cli: String { isDev ? "drv-dev" : "drv" }
    var bundleID: String { isDev ? "solutions.deeptech.remoteviewer.dev" : "solutions.deeptech.remoteviewer" }
    var daemonID: String { bundleID + ".daemon" }
    var socketDirectory: String { "/var/run/deep-remote-viewer" + (isDev ? "-dev" : "") }
    var clipboardDirectory: String { isDev ? "DeepRemoteViewerDevClipboard" : "DeepRemoteViewerClipboard" }
    var cookieName: String { isDev ? "drv_dev_direct" : "drv_direct" }
    var localPort: UInt16 { isDev ? 17582 : 17581 }
    var remotePort: Int { isDev ? 7445 : 7443 }
    var directPort: UInt16 { isDev ? 7446 : 7444 }

    func settingsURL(in root: URL) -> URL {
        root.appendingPathComponent(name).appendingPathComponent("settings.json")
    }

    // Neither LAN listener may bind a local control or Serve port.
    static let controlPorts = [production, development].map { Int($0.localPort) }
    static let servePorts = [production, development].map(\.remotePort)
    static func allowsDirectPort(_ port: Int) -> Bool {
        (1024...65535).contains(port) && !controlPorts.contains(port) && !servePorts.contains(port)
    }
    static let portError = "Direct port must be between 1024 and 65535 (excluding 7443, 7445, 17581 and 17582)."
}
