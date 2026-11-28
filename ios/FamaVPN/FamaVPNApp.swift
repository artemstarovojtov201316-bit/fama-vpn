import SwiftUI

@main
struct FamaVPNApp: App {
    @StateObject private var store = Store()
    @StateObject private var tunnel = TunnelManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(tunnel)
                .preferredColorScheme(.dark)
        }
    }
}