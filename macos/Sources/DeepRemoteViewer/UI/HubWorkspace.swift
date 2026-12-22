import AppKit
import SwiftUI

extension HubState {
    var permissionsReady: Bool { screenRecording && accessibility }

    var sharingQRURL: String? {
        guard permissionsReady else { return nil }
        switch shareTab {
        case .tailscale: return networkError == nil ? remoteURL : nil
        case .direct: return directError == nil ? directQRURL : nil
        }
    }
}

@MainActor
final class HubWorkspace: ObservableObject {
    enum Page { case devices, settings }

    let model: HubViewModel
    @Published private(set) var state: HubState
    @Published var page: Page = .devices
    private(set) var qrImage: NSImage?

    init(model: HubViewModel) {
        self.model = model
        state = model.makeState()
        qrImage = state.sharingQRURL.flatMap(QRCodeImage.make)
    }

    func update(_ snapshot: HubState) {
        if snapshot.sharingQRURL != state.sharingQRURL {
            qrImage = snapshot.sharingQRURL.flatMap(QRCodeImage.make)
        }
        state = snapshot
    }

    // Resolve by ID at click time. Discovery can reorder, update or remove cards.
    private func currentPeer(_ id: String) -> DesktopPeer? {
        state.peers.first { $0.id == id }
    }

    func showSettings(_ destination: SettingsPage? = nil) {
        model.settings.refresh()
        if let destination { model.settings.page = destination }
        page = .settings
    }

    func connect(_ id: String) {
        guard let peer = currentPeer(id), peer.available else { return }
        model.connect(to: peer)
    }

    func wake(_ id: String) {
        guard let peer = currentPeer(id), !peer.available, peer.canWake else { return }
        model.wake(peer: peer)
    }

    func copy(_ id: String, to pasteboard: NSPasteboard = .general) {
        guard let peer = currentPeer(id) else { return }
        model.copyPeerURL(peer, pasteboard: pasteboard)
    }
}

extension DesktopPeer {
    var isRelay: Bool { networkPath?.hasPrefix("relay:") == true }

    @MainActor var routeLabel: String {
        guard available else { return AppLanguage.t("devices.offline") }
        if isRelay {
            let region = String((networkPath ?? "").dropFirst(6))
            return region.isEmpty ? "DERP" : "DERP (\(region))"
        }
        return networkPath == "direct" ? AppLanguage.t("hub.direct") : "Tailscale"
    }

    @MainActor var timing: String {
        if !available { return lastSeen.map { AppLanguage.shared.relativeTime(from: $0) } ?? "" }
        return latencyMs.map { "\($0) ms" } ?? ""
    }

}

/// Bridge existing sharing, permission and browser controls without
/// re-creating their targets or popovers when a peer refreshes.
private struct HubControl: NSViewRepresentable {
    let control: NSView

    func makeNSView(context: Context) -> NSView { control }
    func updateNSView(_ nsView: NSView, context: Context) {}
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSView, context: Context) -> CGSize? {
        let size = nsView.fittingSize
        return CGSize(width: proposal.width ?? size.width, height: size.height)
    }
}

@MainActor
struct HubShell: View {
    @ObservedObject var workspace: HubWorkspace
    let permissions: NSView
    let status: NSTextField
    let networkPopup: NSPopUpButton
    let tailscale: NSView
    let direct: NSView
    let empty: NSView
    let browserPopup: NSPopUpButton
    @State private var enlarged = false

    private var state: HubState { workspace.state }
    static func compact(width: CGFloat) -> Bool { width <= 540 }

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            if workspace.page == .settings {
                SettingsView(model: workspace.model.settings)
            } else {
                GeometryReader { geometry in
                    let width = geometry.size.width
                    if Self.compact(width: width) || !state.permissionsReady {
                        ScrollView {
                            VStack(spacing: 14) {
                                if !state.permissionsReady { HubControl(control: permissions) }
                                sharing(compact: true)
                                devicesHeader(narrow: false)
                                cards
                            }.padding(14)
                        }
                    } else {
                        HStack(alignment: .top, spacing: 16) {
                            ScrollView {
                                sharing(compact: false)
                                    .padding(1)
                            }.frame(width: width < 640 ? 204 : 222)
                            VStack(spacing: 10) {
                                devicesHeader(narrow: width < 665)
                                ScrollView { cards.padding(1) }
                            }
                        }
                        .padding(16)
                    }
                }
            }
        }
    }

    private func sharing(compact: Bool) -> some View {
        let layout = compact ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(spacing: 14))
        return layout {
            VStack(spacing: 9) {
                if !compact && !(state.shareTab == .direct && state.directEnabled) {
                    DeviceOutline(
                        laptop: HostController.localDeviceType == "laptop",
                        compactDesktop: HostController.localDeviceType == "desktop"
                    )
                    .stroke(style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    .frame(width: 78, height: 62)
                }
                Text(AppLanguage.t("hub.share", ["name": state.deviceName]))
                    .font(.system(size: 19, weight: .semibold))
                    .lineLimit(2).truncationMode(.middle).help(state.deviceName)
                HStack(spacing: 4) {
                    if state.sharingQRURL == nil && state.permissionsReady {
                        if state.shareTab == .direct && state.remoteURL != nil && state.networkError == nil {
                            Text("Tailscale ·")
                        } else if state.shareTab == .tailscale && state.directEnabled && state.directError == nil {
                            Text("LAN / VPN ·")
                        }
                    }
                    HubControl(control: status).fixedSize()
                }.font(.callout)
                if state.permissionsReady {
                    HubControl(control: networkPopup)
                    if state.shareTab == .direct {
                        HubControl(control: direct)
                    } else if state.sharingQRURL == nil {
                        HubControl(control: tailscale)
                    }
                    if state.sharingQRURL != nil || (state.shareTab == .direct && state.directEnabled) {
                        shareActions
                    }
                }
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: compact ? 8 : 14) {
                if let image = workspace.qrImage {
                    Button {
                        enlarged.toggle()
                    } label: {
                        code(image, size: compact ? 70 : state.shareTab == .direct ? 90 : 110)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(AppLanguage.t("share.scanOrCopy"))
                    .popover(isPresented: $enlarged) {
                        code(image, size: 224).padding(12)
                    }
                    Divider()
                }
                LocalUnlockSwitch(model: workspace.model.settings) {
                    workspace.showSettings(.unlock)
                }
            }.frame(maxWidth: .infinity)
        }
        .multilineTextAlignment(.center)
        .padding(compact ? 12 : 16)
        .cardSurface()
        .onChange(of: state.sharingQRURL) { _ in enlarged = false }
    }

    private var shareActions: some View {
        let lan = state.shareTab == .direct
        let copied = lan ? state.directCopied : state.copied
        return HStack(spacing: 6) {
            Button {
                if lan { workspace.model.copyDirectURL() } else { workspace.model.copyURL() }
            } label: {
                Label(
                    AppLanguage.t(copied ? "share.copied" : "share.copyLink"),
                    systemImage: copied ? "checkmark" : "link"
                )
                .frame(maxWidth: .infinity)
            }.disabled(state.sharingQRURL == nil)
            if lan {
                Button {
                    workspace.model.rotateDirectToken()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .accessibilityLabel(AppLanguage.t("direct.rotateHelp"))
                .help(AppLanguage.t("direct.rotateHelp"))
            }
        }.controlSize(.large)
    }

    private func code(_ image: NSImage, size: CGFloat) -> some View {
        Image(nsImage: image).resizable().interpolation(.high)
            .frame(width: size, height: size)
            .padding(7).background(.white, in: RoundedRectangle(cornerRadius: 9))
    }

    private func devicesHeader(narrow: Bool) -> some View {
        HStack(spacing: 6) {
            Text(AppLanguage.t("devices.title")).font(.system(size: 17, weight: .semibold))
                .lineLimit(1).minimumScaleFactor(0.85)
            if state.discovering && state.peers.isEmpty {
                ProgressView().controlSize(.small)
            } else {
                Button {
                    workspace.model.refreshPeers()
                } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(AppLanguage.t("hub.refresh"))
                .help(AppLanguage.t("hub.refresh") + " (⌘R)")
            }
            Spacer(minLength: 0)
            if !narrow { Text(AppLanguage.t("browser.open")).foregroundStyle(.secondary) }
            HubControl(control: browserPopup).frame(width: narrow ? 126 : 156)
        }
    }

    private var cards: some View {
        LazyVStack(spacing: 10) {
            if let message = state.displayError {
                Label(message, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
            }
            if state.peers.isEmpty { HubControl(control: empty) }
            ForEach(state.peers, id: \.id) { peer in
                DeviceCard(workspace: workspace, peer: peer)
            }
        }
    }
}

extension View {
    fileprivate func cardSurface() -> some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return self.background(Color(nsColor: .controlBackgroundColor).opacity(0.65), in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.15)))
    }
}

@MainActor
private struct LocalUnlockSwitch: View {
    @ObservedObject var model: SettingsModel
    let showSettings: () -> Void
    @State private var confirmation: UnlockAction?

    var body: some View {
        let pending = model.unlockStatus == .requiresApproval
        let title = AppLanguage.t("hub.localUnlock")
        let status = AppLanguage.t(model.unlockStatusKey)
        VStack(spacing: 6) {
            Button(action: showSettings) {
                VStack(spacing: 3) {
                    Text(title).fontWeight(.medium)
                    Text(status).font(.caption).foregroundStyle(pending ? Color.orange : .secondary)
                }
            }.buttonStyle(.plain)
            if pending {
                Button(AppLanguage.t("unlock.approve"), action: showSettings)
            } else {
                Toggle(
                    AppLanguage.t(model.unlockStatus == .enabled ? "hub.enabled" : "hub.disabled"),
                    isOn: Binding(
                        get: { model.unlockStatus == .enabled },
                        set: { confirmation = model.requestedUnlockAction(enabled: $0) }
                    )
                )
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(model.unlockAction == nil)
                .accessibilityLabel(title)
                .help(status)
            }
        }
        .unlockConfirmation($confirmation, model: model)
        .onChange(of: model.unlockError) { error in
            if error != nil { showSettings() }
        }
    }
}

@MainActor
private struct DeviceCard: View {
    @ObservedObject var workspace: HubWorkspace
    let peer: DesktopPeer
    @State private var expanded = false
    private var state: HubState { workspace.state }
    private static let troubleshooting = URL(
        string:
            "https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/blob/main/SKILL.md#4-troubleshooting-diagnostics--lag--relay--direct"
    )!

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 14) {
                DeviceOutline(laptop: peer.deviceType != "desktop", compactDesktop: false)
                    .stroke(style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                    .frame(width: 55, height: 44)
                    .foregroundStyle(peer.available ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 5) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) {
                            name.fixedSize()
                            path
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            name
                            path
                        }
                    }
                    if state.incomingPeerIDs.contains(peer.id) || peer.viewing {
                        Text(
                            AppLanguage.t(
                                state.incomingPeerIDs.contains(peer.id) ? "devices.controlling" : "devices.connected")
                        )
                        .font(.callout).foregroundStyle(.green)
                    }
                    Button {
                        expanded.toggle()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "lock")
                            Text(
                                AppLanguage.t("footer.remoteUnlock") + " · "
                                    + AppLanguage.t("hub." + peer.unlockStatus.rawValue)
                            )
                            .multilineTextAlignment(.leading)
                            Image(systemName: expanded ? "chevron.down" : "chevron.right").font(.caption2)
                        }
                    }.buttonStyle(.plain).font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            if expanded {
                Text(AppLanguage.t("hub." + peer.unlockStatus.rawValue + "Help"))
                    .foregroundStyle(.secondary).font(.callout)
            }
            if !peer.available, let feedback = state.peerWakeFeedback[peer.id] {
                Text(feedback.message).foregroundStyle(feedback.isError ? Color.orange : .secondary)
                    .help(feedback.detail ?? feedback.message)
            }
            HStack(spacing: 10) {
                if let url = peer.url {
                    let copied = state.copiedPeerID == peer.id
                    Button {
                        workspace.copy(peer.id)
                    } label: {
                        Label(
                            AppLanguage.t(copied ? "share.copied" : "share.copyLink"),
                            systemImage: copied ? "checkmark" : "link"
                        ).frame(maxWidth: .infinity)
                    }.help(url.absoluteString)
                }
                if peer.available || peer.canWake {
                    let busy = state.connectingPeerIDs.contains(peer.id) || state.wakingPeerIDs.contains(peer.id)
                    let show = peer.viewing && !state.incomingPeerIDs.contains(peer.id)
                    Button {
                        if peer.available { workspace.connect(peer.id) } else { workspace.wake(peer.id) }
                    } label: {
                        HStack {
                            if busy { ProgressView().controlSize(.small) }
                            Text(
                                AppLanguage.t(
                                    !peer.available ? "devices.wake" : show ? "devices.show" : "devices.connect"))
                            Image(systemName: peer.available ? "arrow.up.right" : "power")
                        }.frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).disabled(busy)
                }
            }.controlSize(.large)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .cardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityLabel(peer.name)
    }

    private var name: some View {
        Text(peer.name).font(.system(size: 16, weight: .semibold)).lineLimit(1).truncationMode(.middle).help(peer.name)
    }

    private var path: some View {
        let parts = peer.available ? [peer.timing, peer.routeLabel] : [peer.routeLabel, peer.timing]
        let text = Label(
            parts.filter { !$0.isEmpty }.joined(separator: " · "),
            systemImage: peer.available ? "cellularbars" : "moon"
        )
        .font(.callout).monospacedDigit()
        return Group {
            if peer.available && peer.isRelay {
                Link(destination: Self.troubleshooting) { text }.foregroundStyle(.orange)
            } else {
                text.foregroundStyle(.secondary)
            }
        }
    }
}
