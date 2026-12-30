import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var monitor: DeviceMonitor
    @EnvironmentObject var gameMode: GameModeManager
    @EnvironmentObject var store: ReportStore
    @State private var tab: AppTab = .dashboard

    var body: some View {
        ZStack(alignment: .bottom) {
            AppBackground()
            Group {
                switch tab {
                case .dashboard:
                    DashboardView(tab: $tab)
                case .optimize:
                    OptimizeView()
                case .report:
                    ReportView()
                case .guide:
                    GuideView()
                }
            }
            TabBar(selection: $tab)
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $gameMode.showSession) {
            GameSessionView()
                .environmentObject(monitor)
                .environmentObject(gameMode)
                .environmentObject(store)
        }
        .onAppear {
            monitor.refresh()
            monitor.refreshNotificationStatus()
        }
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            monitor.refresh()
        }
    }
}

struct TabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selection = tab
                    }
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(selection == tab ? Theme.cyan : Theme.textDim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(selection == tab ? Theme.cyan.opacity(0.12) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(hex: 0x0A1428).opacity(0.94))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Theme.cyan.opacity(0.22), lineWidth: 1)
                )
                .shadow(color: Theme.cyan.opacity(0.15), radius: 18, x: 0, y: 6)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }
}
