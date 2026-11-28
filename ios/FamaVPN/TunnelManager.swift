import Foundation
import Combine

/// Состояние подключения.
enum TunnelState {
    case disconnected
    case connecting
    case connected
    case error(String)
}

/// Управление подключением.
///
/// Бета-версия: туннель не поднимается — для реального трафика нужен
/// NetworkExtension (Packet Tunnel) с движком VLESS/Reality и платный
/// Apple Developer аккаунт. Здесь реализован интерфейс и проверка сервера,
/// чтобы приложение собиралось и устанавливалось на любой iPhone.
@MainActor
final class TunnelManager: ObservableObject {

    @Published private(set) var state: TunnelState = .disconnected

    var isConnected: Bool {
        if case .connected = state { return true }
        return false
    }

    func connect(server: VlessServer) async {
        state = .connecting

        // Проверяем доступность сервера, чтобы дать осмысленный ответ
        let latency = await PingService.ping(host: server.address, port: server.port)

        guard latency != nil else {
            state = .error("Сервер недоступен")
            return
        }

        // Туннель в бете не устанавливается
        state = .error("Бета: туннель не подключён")
    }

    func disconnect() {
        state = .disconnected
    }
}