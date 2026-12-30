import SwiftUI

@main
struct FPSBoostApp: App {
    @StateObject private var monitor = DeviceMonitor()
    @StateObject private var booster = BoostManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(monitor)
                .environmentObject(booster)
                .preferredColorScheme(.dark)
        }
    }
}
