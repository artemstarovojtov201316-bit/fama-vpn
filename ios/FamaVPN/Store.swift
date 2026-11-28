import Foundation
import Combine
import SwiftUI

/// Хранилище серверов и настроек (UserDefaults + JSON).
@MainActor
final class Store: ObservableObject {
    @Published var servers: [VlessServer] = []
    @Published var selectedIndex: Int = 0
    @Published var pingByServer: [UUID: Int] = [:]
    @Published var pingInProgress: Set<UUID> = []

    private let defaults = UserDefaults.standard
    private let serversKey = "fama.servers"
    private let selectedKey = "fama.selectedIndex"

    init() {
        load()
    }

    var selectedServer: VlessServer? {
        guard !servers.isEmpty else { return nil }
        return servers[min(max(selectedIndex, 0), servers.count - 1)]
    }

    func load() {
        if let data = defaults.data(forKey: serversKey),
           let decoded = try? JSONDecoder().decode([VlessServer].self, from: data) {
            servers = decoded
        }
        selectedIndex = defaults.integer(forKey: selectedKey)
        if selectedIndex >= servers.count { selectedIndex = 0 }
    }

    func save() {
        if let data = try? JSONEncoder().encode(servers) {
            defaults.set(data, forKey: serversKey)
        }
        defaults.set(selectedIndex, forKey: selectedKey)
    }

    func add(_ incoming: [VlessServer]) -> Int {
        var added = 0
        for server in incoming where !server.address.isEmpty {
            let duplicate = servers.contains {
                $0.address.caseInsensitiveCompare(server.address) == .orderedSame &&
                $0.port == server.port &&
                $0.userId == server.userId
            }
            if !duplicate {
                servers.append(server)
                added += 1
            }
        }
        if added > 0 {
            selectedIndex = servers.count - 1
            save()
        }
        return added
    }

    func delete(at offsets: IndexSet) {
        servers.remove(atOffsets: offsets)
        if selectedIndex >= servers.count {
            selectedIndex = max(0, servers.count - 1)
        }
        save()
    }

    func delete(id: UUID) {
        servers.removeAll { $0.id == id }
        if selectedIndex >= servers.count {
            selectedIndex = max(0, servers.count - 1)
        }
        save()
    }

    func select(_ index: Int) {
        guard index >= 0 && index < servers.count else { return }
        selectedIndex = index
        save()
    }
}