import Foundation
import Network

/// Замер задержки TCP-соединением до сервера.
enum PingService {

    static func ping(host: String, port: Int, timeout: TimeInterval = 3) async -> Int? {
        guard !host.isEmpty else { return nil }

        var best: Int?
        for _ in 0..<3 {
            if let ms = await singlePing(host: host, port: port, timeout: timeout) {
                best = min(best ?? Int.max, ms)
            }
        }
        return best
    }

    private static func singlePing(host: String, port: Int, timeout: TimeInterval) async -> Int? {
        await withCheckedContinuation { continuation in
            let queue = DispatchQueue(label: "fama.ping")
            let connection = NWConnection(
                host: NWEndpoint.Host(host),
                port: NWEndpoint.Port(rawValue: UInt16(clamping: port)) ?? 443,
                using: .tcp
            )

            let started = Date()
            var finished = false

            let finish: (Int?) -> Void = { result in
                guard !finished else { return }
                finished = true
                connection.cancel()
                continuation.resume(returning: result)
            }

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    let ms = Int(Date().timeIntervalSince(started) * 1000)
                    finish(ms)
                case .failed, .cancelled:
                    finish(nil)
                default:
                    break
                }
            }

            connection.start(queue: queue)

            queue.asyncAfter(deadline: .now() + timeout) {
                finish(nil)
            }
        }
    }
}