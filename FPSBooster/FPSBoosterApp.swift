import SwiftUI

@main
struct FPSBoosterApp: App {
    @StateObject private var monitor = DeviceMonitor()
    @StateObject private var gameMode = GameModeManager()
    @StateObject private var store = ReportStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
                .environmentObject(gameMode)
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
