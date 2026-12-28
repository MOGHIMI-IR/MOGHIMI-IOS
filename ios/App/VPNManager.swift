import Foundation
import Combine
import NetworkExtension

/// Installs and controls only Moghimi's own Packet Tunnel configuration.
/// It never edits, enables, disables, or removes another VPN provider's profile.
@MainActor
final class VPNManager: ObservableObject {
    @Published var status: NEVPNStatus = .invalid
    private var manager: NETunnelProviderManager?

    init() {
        NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: nil, queue: .main
        ) { [weak self] note in
            guard let changedConnection = note.object as? NEVPNConnection else { return }
            Task { @MainActor [weak self] in
                guard let self,
                      let ownConnection = self.manager?.connection,
                      changedConnection === ownConnection else { return }
                self.status = changedConnection.status
            }
        }
        Task { await load() }
    }

    /// The iOS API exposes only tunnel configurations owned by this app.
    /// Filter again by both our provider bundle ID and our exact display name,
    /// so duplicate or unrelated configurations are never selected by position.
    func load() async {
        let managers = (try? await NETunnelProviderManager.loadAllFromPreferences()) ?? []
        manager = managers.first(where: isMoghimiConfiguration)
        status = manager?.connection.status ?? .disconnected
    }

    private func isMoghimiConfiguration(_ candidate: NETunnelProviderManager) -> Bool {
        guard candidate.localizedDescription == AppGroup.vpnProfileName,
              let proto = candidate.protocolConfiguration as? NETunnelProviderProtocol else {
            return false
        }
        return proto.providerBundleIdentifier == AppGroup.tunnelBundleId
    }

    private func makeManager() -> NETunnelProviderManager {
        let m = NETunnelProviderManager()
        let proto = NETunnelProviderProtocol()
        proto.providerBundleIdentifier = AppGroup.tunnelBundleId
        proto.serverAddress = AppGroup.vpnProfileName
        m.protocolConfiguration = proto
        m.localizedDescription = AppGroup.vpnProfileName
        m.isEnabled = true
        return m
    }

    func connect() async throws {
        let m = manager ?? makeManager()
        guard isMoghimiConfiguration(m) else {
            throw NSError(
                domain: "com.moghimi.vpn.ios",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "پروفایل اختصاصی مقیمی برای اتصال معتبر نیست."]
            )
        }
        m.isEnabled = true
        // Saving this one app-owned provider is required by iOS. It does not
        // replace or remove other VPN profiles or change Wi-Fi preferences.
        try await m.saveToPreferences()
        try await m.loadFromPreferences()
        manager = m
        try m.connection.startVPNTunnel()
    }

    func disconnect() {
        guard let manager, isMoghimiConfiguration(manager) else { return }
        manager.connection.stopVPNTunnel()
    }

    var isConnected: Bool { status == .connected }
    var isBusy: Bool {
        status == .connecting || status == .disconnecting || status == .reasserting
    }
}
