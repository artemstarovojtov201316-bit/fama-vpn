import Foundation
import NetworkExtension
import Combine

/// Состояние подключения.
enum TunnelState {
    case disconnected
    case connecting
    case connected
    case error(String)
}

/// Управление VPN-профилем iOS (NetworkExtension).
///
/// ВАЖНО: для реального туннеля нужен Packet Tunnel Provider (расширение)
/// с движком VLESS/Reality — например, sing-box или Xray, собранный как
/// App Extension. Здесь настраивается и сохраняется профиль, а запуск
/// туннеля выполняется через `NETunnelProviderManager`.
@MainActor
final class TunnelManager: ObservableObject {

    /// Bundle ID расширения-туннеля. Укажите свой после добавления target.
    private let providerBundleIdentifier = "com.famavpn.app.tunnel"

    @Published private(set) var state: TunnelState = .disconnected
    @Published private(set) var manager: NETunnelProviderManager?

    var isConnected: Bool {
        if case .connected = state { return true }
        return false
    }

    init() {
        Task { await reload() }
    }

    // MARK: - Профиль

    func reload() async {
        do {
            let managers = try await NETunnelProviderManager.loadAllFromPreferences()
            manager = managers.first
            refreshState()
        } catch {
            state = .disconnected
        }
    }

    private func refreshState() {
        guard let connection = manager?.connection else {
            state = .disconnected
            return
        }

        switch connection.status {
        case .connected:
            state = .connected
        case .connecting, .reasserting:
            state = .connecting
        case .disconnecting:
            state = .connecting
        default:
            state = .disconnected
        }
    }

    /// Готовит профиль VPN (вызывается перед первым подключением).
    func prepare(server: VlessServer) async throws {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        let manager = managers.first ?? NETunnelProviderManager()

        let proto = NETunnelProviderProtocol()
        proto.providerBundleIdentifier = providerBundleIdentifier
        proto.serverAddress = "\(server.address):\(server.port)"
        proto.providerConfiguration = Self.configuration(for: server)
        proto.disconnectOnSleep = false

        manager.protocolConfiguration = proto
        manager.localizedDescription = "fama vpn — \(server.displayName)"
        manager.isEnabled = true

        try await manager.saveToPreferences()
        try await manager.loadFromPreferences()

        self.manager = manager
    }

    /// Конфигурация, которую получает расширение-туннель.
    static func configuration(for server: VlessServer) -> [String: Any] {
        [
            "name": server.name,
            "address": server.address,
            "port": server.port,
            "uuid": server.userId,
            "flow": server.flow,
            "shortId": server.shortId,
            "publicKey": server.publicKey,
            "fingerprint": server.fingerprint,
            "serverName": server.serverName,
            "transport": server.transport,
            "path": server.path,
            "host": server.host,
            "serviceName": server.serviceName,
            "alpn": server.alpn,
            "security": server.security
        ]
    }

    // MARK: - Подключение

    func connect(server: VlessServer) async {
        do {
            state = .connecting
            try await prepare(server: server)

            guard let manager, let connection = manager.connection else {
                state = .error("Профиль VPN не создан")
                return
            }

            try connection.startVPNTunnel()
            state = .connecting
            observe(connection)
        } catch {
            state = .error(Self.describe(error))
        }
    }

    func disconnect() {
        manager?.connection?.stopVPNTunnel()
        state = .disconnected
    }

    private func observe(_ connection: NEVPNConnection) {
        NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange,
            object: connection,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshState()
            }
        }
    }

    private static func describe(_ error: Error) -> String {
        let ns = error as NSError
        if ns.domain == "NEVPNErrorDomain" {
            switch ns.code {
            case 1: return "Профиль VPN не разрешён (нужна подпись и entitlement)"
            case 5: return "Нет разрешения на VPN — проверьте подпись"
            default: return "Ошибка VPN: \(ns.localizedDescription)"
            }
        }
        return ns.localizedDescription
    }
}