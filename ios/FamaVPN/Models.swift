import Foundation

/// Сервер VLESS (Reality / TLS) с транспортом.
struct VlessServer: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = ""
    var address: String = ""
    var port: Int = 443
    var userId: String = ""          // UUID
    var flow: String = ""            // xtls-rprx-vision (только TCP+Reality)
    var shortId: String = ""
    var publicKey: String = ""
    var fingerprint: String = "chrome"
    var serverName: String = ""      // SNI
    var transport: String = "tcp"    // tcp | ws | grpc | xhttp | httpupgrade
    var path: String = "/"
    var host: String = ""
    var serviceName: String = ""
    var alpn: String = ""
    var security: String = "reality" // reality | tls | none

    var displayName: String { name.isEmpty ? address : name }

    enum CodingKeys: String, CodingKey {
        case id, name, address, port, userId, flow, shortId, publicKey
        case fingerprint, serverName, transport, path, host, serviceName, alpn, security
    }
}

/// Парсер подписок и VLESS-ссылок (аналог десктопного SubManager).
enum SubManager {

    static func parseSubscription(_ text: String) -> [VlessServer] {
        let decoded = decodeBase64(text) ?? text
        return decoded
            .components(separatedBy: .newlines)
            .compactMap { parseVless($0.trimmingCharacters(in: .whitespaces)) }
    }

    static func fetchSubscription(url: String) async throws -> [VlessServer] {
        guard let u = URL(string: url) else { return [] }
        var request = URLRequest(url: u)
        request.timeoutInterval = 20
        request.setValue("fama-vpn/1.0", forHTTPHeaderField: "User-Agent")
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        return parseSubscription(text)
    }

    static func parseVless(_ link: String) -> VlessServer? {
        guard link.lowercased().hasPrefix("vless://") else { return nil }
        var body = String(link.dropFirst("vless://".count))

        var name = ""
        if let hash = body.firstIndex(of: "#") {
            name = body[body.index(after: hash)...].removingPercentEncoding ?? ""
            body = String(body[..<hash])
        }

        var query = ""
        if let q = body.firstIndex(of: "?") {
            query = String(body[body.index(after: q)...])
            body = String(body[..<q])
        }

        guard let at = body.firstIndex(of: "@") else { return nil }
        let uuid = String(body[..<at])
        let hostPort = String(body[body.index(after: at)...])
        guard let colon = hostPort.lastIndex(of: ":") else { return nil }

        let host = hostPort[..<colon].trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        let port = Int(hostPort[hostPort.index(after: colon)...]) ?? 443
        guard !host.isEmpty, !uuid.isEmpty else { return nil }

        var kv: [String: String] = [:]
        for pair in query.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let key = String(parts[0])
            let value = String(parts[1]).removingPercentEncoding ?? String(parts[1])
            kv[key] = value
        }

        var server = VlessServer()
        server.name = name.isEmpty ? host : name
        server.address = host
        server.port = port == 0 ? 443 : port
        server.userId = uuid
        server.transport = (kv["type"] ?? "tcp").lowercased()
        server.security = (kv["security"] ?? "none").lowercased()
        server.flow = kv["flow"] ?? ""
        server.publicKey = kv["pbk"] ?? kv["publicKey"] ?? ""
        server.shortId = kv["sid"] ?? kv["shortId"] ?? ""
        server.serverName = kv["sni"] ?? kv["serverName"] ?? host
        server.fingerprint = kv["fp"] ?? kv["fingerprint"] ?? "chrome"
        server.path = kv["path"] ?? "/"
        server.host = kv["host"] ?? server.serverName
        server.serviceName = kv["serviceName"] ?? ""
        server.alpn = kv["alpn"] ?? ""

        if server.transport != "tcp" { server.flow = "" }
        return server
    }

    private static func decodeBase64(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("vless://") { return nil }

        var normalized = trimmed
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while normalized.count % 4 != 0 { normalized += "=" }

        guard let data = Data(base64Encoded: normalized),
              let decoded = String(data: data, encoding: .utf8),
              decoded.contains("vless://") else { return nil }
        return decoded
    }
}