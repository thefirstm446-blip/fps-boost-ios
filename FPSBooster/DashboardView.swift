import SwiftUI
import UIKit

struct DashboardView: View {
    @EnvironmentObject var monitor: DeviceMonitor
    @EnvironmentObject var gameMode: GameModeManager
    @EnvironmentObject var store: ReportStore
    @Binding var tab: AppTab
    @State private var glow = false

    private let grid = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header
                        overviewSection
                        refreshStrip
                        gameModeCard
                        optimizationCenter
                        oneTapCard
                        reportCard
                        footer
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 120)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Theme.cyan, Theme.neonBlue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                        .shadow(color: Theme.cyan.opacity(glow ? 0.75 : 0.35), radius: glow ? 18 : 8)
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 24, weight: .black))
                        .foregroundColor(Color(hex: 0x031018))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("FPS BOOSTER")
                        .font(.system(size: 23, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .kerning(1.2)
                    Text("ULTIMATE GAMING OPTIMIZER")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.cyan.opacity(0.85))
                        .kerning(1.6)
                }
                Spacer(minLength: 4)
                StatusPill(text: statusText, color: statusColor)
            }
            HStack(spacing: 6) {
                Image(systemName: "iphone")
                Text(monitor.deviceModel)
                Text("·")
                Text("iOS \(monitor.iosVersion)")
                Text("·")
                Text("จอสูงสุด \(monitor.maxHz) Hz")
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(Theme.textDim)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }

    private var statusText: String {
        if monitor.thermalState == .critical { return "ร้อนมาก" }
        if monitor.thermalState == .serious { return "เครื่องร้อน" }
        if monitor.lowPowerMode { return "ประหยัดพลังงาน" }
        return "พร้อมเล่นเกม"
    }

    private var statusColor: Color {
        if monitor.thermalState == .critical || monitor.thermalState == .serious { return Theme.danger }
        if monitor.lowPowerMode { return Theme.warn }
        return Theme.green
    }

    // MARK: - Performance Overview

    private var score: Int {
        OptimizationEngine.score(for: monitor)
    }

    private var scoreColor: Color {
        if score >= 85 { return Theme.green }
        if score >= 60 { return Theme.warn }
        return Theme.danger
    }

    private var batteryColor: Color {
        if monitor.lowPowerMode { return Theme.warn }
        if monitor.batteryLevel < 20 && !monitor.isCharging { return Theme.danger }
        return Theme.green
    }

    private var networkValue: String {
        if !monitor.networkConnected { return "ออฟไลน์" }
        if let ping = monitor.pingMs { return "\(Int(ping)) ms" }
        return "ออนไลน์"
    }

    private var networkCaption: String {
        if !monitor.networkConnected { return "ไม่ได้เชื่อมต่อ" }
        return monitor.isExpensive ? "\(monitor.networkType) · ประหยัดเน็ต" : monitor.networkType
    }

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Performance Overview", subtitle: "สถานะเครื่องแบบสด อัปเดตทุก 2 วินาที")
            LazyVGrid(columns: grid, spacing: 12) {
                OverviewTile(
                    icon: "speedometer",
                    tint: scoreColor,
                    title: "PERFORMANCE",
                    value: "\(score)",
                    unit: "/100",
                    caption: OptimizationEngine.scoreCaption(score)
                )
                OverviewTile(
                    icon: "battery.75",
                    tint: batteryColor,
                    title: "BATTERY",
                    value: "\(monitor.batteryLevel)%",
                    unit: "",
                    caption: monitor.batteryStateText
                )
                OverviewTile(
                    icon: "wifi",
                    tint: monitor.networkConnected ? Theme.cyan : Theme.danger,
                    title: "NETWORK",
                    value: networkValue,
                    unit: "",
                    caption: networkCaption
                )
                OverviewTile(
                    icon: "internaldrive.fill",
                    tint: monitor.storageFreeGB < 3 ? Theme.danger : Theme.violet,
                    title: "STORAGE",
                    value: String(format: "%.1f", monitor.storageFreeGB),
                    unit: "GB",
                    caption: String(format: "ว่างจาก %.0f GB", monitor.storageTotalGB)
                )
            }
        }
    }

    private var refreshStrip: some View {
        GlassCard(padding: 16) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("อัตรารีเฟรชหน้าจอ")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.textDim)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(Int(monitor.refreshRate.rounded()))")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                        Text("Hz")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.cyan)
                    }
                    Text("วัดจากหน้าจอแอปนี้ · สูงสุด \(monitor.maxHz) Hz (ไม่ใช่ FPS ในเกม)")
                        .font(.system(size: 10))
                        .foregroundColor(Theme.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Sparkline(values: monitor.refreshHistory, color: Theme.cyan)
                    .frame(width: 100, height: 46)
            }
        }
    }

    // MARK: - Game Mode

    private var gameModeCard: some View {
        GlassCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "gamecontroller.fill")
                        .foregroundColor(gameMode.isActive ? Theme.green : Theme.cyan)
                    Text("Game Mode")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    if gameMode.isActive {
                        StatusPill(text: "ACTIVE", color: Theme.green)
                    } else {
                        StatusPill(text: "พร้อมใช้งาน", color: Theme.textDim)
                    }
                }
                if gameMode.isActive, let started = gameMode.startedAt {
                    TimelineView(.periodic(from: Date(), by: 1.0)) { context in
                        HStack(spacing: 8) {
                            Image(systemName: "timer")
                                .foregroundColor(Theme.cyan)
                            Text("เล่นมาแล้ว \(TimeText.clock(from: started, to: context.date))")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .monospacedDigit()
                        }
                    }
                } else {
                    Text("เตรียมเครื่องก่อนเล่น: ตรวจโฟกัส การแจ้งเตือน แบตเตอรี่ พื้นที่ เครือข่าย และความร้อน แล้วปรับสิ่งที่ iOS ให้แอปทำได้จริง")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    gameMode.start(monitor: monitor, store: store)
                } label: {
                    HStack(spacing: 10) {
                        if gameMode.isStarting {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Color(hex: 0x031018)))
                        } else {
                            Image(systemName: "play.fill")
                        }
                        Text("START GAME MODE")
                    }
                }
                .buttonStyle(PrimaryGlowButtonStyle())
                .disabled(gameMode.isActive || gameMode.isStarting)
                .opacity((gameMode.isActive || gameMode.isStarting) ? 0.4 : 1)

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    gameMode.finish(monitor: monitor, store: store)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "stop.fill")
                        Text("END GAME MODE")
                    }
                }
                .buttonStyle(GhostButtonStyle(color: Theme.danger))
                .disabled(!gameMode.isActive)
                .opacity(gameMode.isActive ? 1 : 0.35)
            }
        }
    }

    // MARK: - Optimization Center

    private var optimizationCenter: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Optimization Center", subtitle: "แตะเพื่อตรวจและตั้งค่าแต่ละหมวด")
            LazyVGrid(columns: grid, spacing: 12) {
                ForEach(OptimizationCategory.allCases) { category in
                    NavigationLink {
                        CategoryDetailView(category: category)
                    } label: {
                        CategoryTile(
                            category: category,
                            status: categoryStatus(category),
                            statusColor: categoryColor(category)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func categoryStatus(_ category: OptimizationCategory) -> String {
        switch category {
        case .performance:
            return "\(score)/100"
        case .battery:
            return "\(monitor.batteryLevel)%"
        case .network:
            return networkValue
        case .thermal:
            return monitor.thermalText
        }
    }

    private func categoryColor(_ category: OptimizationCategory) -> Color {
        switch category {
        case .performance:
            return scoreColor
        case .battery:
            return batteryColor
        case .network:
            return monitor.networkConnected ? Theme.cyan : Theme.danger
        case .thermal:
            if monitor.thermalLevel == 0 { return Theme.green }
            if monitor.thermalLevel == 1 { return Theme.warn }
            return Theme.danger
        }
    }

    private var oneTapCard: some View {
        GlassCard(padding: 16) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    tab = .optimize
                }
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Theme.cyan.opacity(0.16))
                            .frame(width: 46, height: 46)
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Theme.cyan)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("One-Tap Optimization")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text("ตรวจทั้งเครื่อง เลือกสิ่งที่ต้องการ แล้วปรับได้ทันที")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.cyan)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var latestReportText: String {
        if let latest = store.latest {
            return "ล่าสุด: \(latest.title)"
        }
        return "ยังไม่มีรายงาน"
    }

    private var reportCard: some View {
        GlassCard(padding: 16) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    tab = .report
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Theme.violet)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Optimization Report")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text(latestReportText)
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textDim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.textDim)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var footer: some View {
        Text("FPS Booster · ทำงานในเครื่อง ไม่ส่งข้อมูลออกไป · ไม่ใช้ API ส่วนตัว")
            .font(.system(size: 11))
            .foregroundColor(Theme.textDim)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
    }
}

// MARK: - Components

struct OverviewTile: View {
    let icon: String
    let tint: Color
    let title: String
    let value: String
    let unit: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(tint)
                Text(title)
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.textDim)
                    .kerning(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 25, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(tint)
                }
            }
            Text(caption)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(Theme.textDim)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.cardTop.opacity(0.86), Theme.cardBottom.opacity(0.92)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(tint.opacity(0.25), lineWidth: 1)
                )
                .shadow(color: tint.opacity(0.08), radius: 14, x: 0, y: 6)
        )
    }
}

struct CategoryTile: View {
    let category: OptimizationCategory
    let status: String
    let statusColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(category.tint.opacity(0.16))
                        .frame(width: 38, height: 38)
                    Image(systemName: category.icon)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(category.tint)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.textDim)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(category.title)
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(category.shortTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.textDim)
            }
            Text(status)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundColor(statusColor)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.cardTop.opacity(0.86), Theme.cardBottom.opacity(0.92)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(category.tint.opacity(0.25), lineWidth: 1)
                )
        )
    }
}
