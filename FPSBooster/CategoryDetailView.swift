import SwiftUI
import UIKit

struct CategoryDetailView: View {
    let category: OptimizationCategory
    @EnvironmentObject var monitor: DeviceMonitor
    @State private var resultText = ""

    private let grid = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    heroCard
                    if !resultText.isEmpty {
                        resultBanner
                    }
                    metricsGrid
                    recsCard
                    limitsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private var resultBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(Theme.green)
            Text(resultText)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.green.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Hero

    private var heroMetric: String {
        switch category {
        case .performance:
            return "\(OptimizationEngine.score(for: monitor)) / 100"
        case .battery:
            return "\(monitor.batteryLevel)%"
        case .network:
            if !monitor.networkConnected { return "ออฟไลน์" }
            if let ping = monitor.pingMs { return String(format: "%.0f ms", ping) }
            return "ออนไลน์"
        case .thermal:
            return monitor.thermalText
        }
    }

    private var heroCard: some View {
        GlassCard(padding: 18) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(category.tint.opacity(0.16))
                        .frame(width: 58, height: 58)
                    Image(systemName: category.icon)
                        .font(.system(size: 25, weight: .bold))
                        .foregroundColor(category.tint)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(category.shortTitle)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.textDim)
                    Text(heroMetric)
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(category.subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - Metrics

    private struct MetricItem: Identifiable {
        let id: String
        let icon: String
        let title: String
        let value: String
        let note: String
        let tint: Color
    }

    private var pingText: String {
        if let ping = monitor.pingMs {
            return String(format: "%.0f ms", ping)
        }
        return "ยังไม่วัด"
    }

    private var avgPingText: String {
        guard !monitor.pingHistory.isEmpty else { return "-" }
        let total = monitor.pingHistory.reduce(0, +)
        let avg = total / Double(monitor.pingHistory.count)
        return String(format: "%.0f ms", avg)
    }

    private var thermalNote: String {
        switch monitor.thermalLevel {
        case 0: return "ไม่มีการลดประสิทธิภาพจากความร้อน"
        case 1: return "เริ่มอุ่น ควรถอดเคส"
        case 2: return "ร้อน เกมจะลดเฟรมเอง"
        default: return "ร้อนมาก หยุดเล่นและพักเครื่อง"
        }
    }

    private var thermalTint: Color {
        if monitor.thermalLevel == 0 { return Theme.green }
        if monitor.thermalLevel == 1 { return Theme.warn }
        return Theme.danger
    }

    private var metrics: [MetricItem] {
        switch category {
        case .performance:
            return [
                MetricItem(id: "hz", icon: "display", title: "รีเฟรชหน้าจอ", value: String(format: "%.0f Hz", monitor.refreshRate), note: "วัดจากหน้าจอแอปนี้ · สูงสุด \(monitor.maxHz) Hz", tint: Theme.cyan),
                MetricItem(id: "cache", icon: "trash.fill", title: "แคชแอปนี้", value: String(format: "%.2f MB", monitor.appCacheMB), note: "ล้างได้ทันทีจากแอป", tint: Theme.green),
                MetricItem(id: "ram", icon: "memorychip", title: "RAM ที่แอปใช้", value: String(format: "%.0f MB", monitor.memoryUsedMB), note: String(format: "เครื่องมี RAM %.0f GB", monitor.memoryTotalMB / 1024.0), tint: Theme.violet),
                MetricItem(id: "storage", icon: "internaldrive.fill", title: "พื้นที่ว่าง", value: String(format: "%.1f GB", monitor.storageFreeGB), note: String(format: "จากทั้งหมด %.0f GB", monitor.storageTotalGB), tint: Theme.neonBlue)
            ]
        case .battery:
            return [
                MetricItem(id: "level", icon: "battery.75", title: "แบตเตอรี่", value: "\(monitor.batteryLevel)%", note: monitor.batteryStateText, tint: Theme.green),
                MetricItem(id: "lpm", icon: "leaf.fill", title: "ประหยัดพลังงาน", value: monitor.lowPowerMode ? "เปิด" : "ปิด", note: monitor.lowPowerMode ? "ควรปิดก่อนเล่น" : "ปิดอยู่ ดีแล้ว", tint: monitor.lowPowerMode ? Theme.warn : Theme.green),
                MetricItem(id: "bright", icon: "sun.max.fill", title: "ความสว่างจอ", value: "\(Int(monitor.screenBrightness * 100))%", note: "แนะนำ 40-50% ระหว่างเล่น", tint: Theme.warn),
                MetricItem(id: "uptime", icon: "clock.fill", title: "เปิดเครื่องมาแล้ว", value: String(format: "%.1f ชม.", monitor.uptimeHours), note: "รีสตาร์ตช่วยล้างงานค้างได้", tint: Theme.cyan)
            ]
        case .network:
            return [
                MetricItem(id: "type", icon: "wifi", title: "ประเภทเครือข่าย", value: monitor.networkType, note: monitor.networkConnected ? "เชื่อมต่ออยู่" : "ไม่ได้เชื่อมต่อ", tint: Theme.neonBlue),
                MetricItem(id: "ping", icon: "antenna.radiowaves.left.and.right", title: "เวลาเชื่อมต่อ", value: pingText, note: "วัดจริงด้วย HTTPS", tint: Theme.cyan),
                MetricItem(id: "pingavg", icon: "chart.line.uptrend.xyaxis", title: "ค่าเฉลี่ยล่าสุด", value: avgPingText, note: "จาก \(monitor.pingHistory.count) ครั้ง", tint: Theme.violet),
                MetricItem(id: "data", icon: "externaldrive.fill", title: "ประหยัดข้อมูล", value: monitor.isExpensive ? "เปิด" : "ปิด", note: "โหมดประหยัดข้อมูลของเครือข่าย", tint: Theme.green)
            ]
        case .thermal:
            return [
                MetricItem(id: "state", icon: "thermometer.medium", title: "สถานะความร้อน", value: monitor.thermalText, note: thermalNote, tint: thermalTint),
                MetricItem(id: "charge", icon: "bolt.fill", title: "กำลังชาร์จ", value: monitor.isCharging ? "ใช่" : "ไม่ใช่", note: monitor.isCharging ? "ชาร์จระหว่างเล่นทำให้ร้อนขึ้น" : "ไม่ได้ชาร์จอยู่", tint: monitor.isCharging ? Theme.warn : Theme.green),
                MetricItem(id: "bright", icon: "sun.max.fill", title: "ความสว่างจอ", value: "\(Int(monitor.screenBrightness * 100))%", note: "ยิ่งสว่างยิ่งร้อน", tint: Theme.warn),
                MetricItem(id: "risk", icon: "flame.fill", title: "ความเสี่ยงร้อนสะสม", value: monitor.thermalRisk ? "มี" : "ไม่มี", note: monitor.thermalRisk ? "ถอดเคสและลดความสว่าง" : "สถานะปกติ", tint: monitor.thermalRisk ? Theme.danger : Theme.green)
            ]
        }
    }

    private var metricsGrid: some View {
        LazyVGrid(columns: grid, spacing: 12) {
            ForEach(metrics) { item in
                StatTile(icon: item.icon, tint: item.tint, title: item.title, value: item.value, note: item.note)
            }
        }
    }

    // MARK: - Recommendations

    private var recsCard: some View {
        let items = OptimizationEngine.recommendations(for: monitor).filter { $0.category == category }
        return GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "checklist")
                        .foregroundColor(category.tint)
                    Text("รายการตรวจและคำแนะนำ")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                ForEach(items) { rec in
                    RecRow(rec: rec) {
                        perform(rec)
                    }
                    if rec.id != items.last?.id {
                        Divider().background(Theme.hairline)
                    }
                }
            }
        }
    }

    private var limitsCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "shield.fill")
                        .foregroundColor(Theme.textDim)
                    Text("ขอบเขตที่ iOS อนุญาต")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                Text("แอปนี้ไม่ปิดแอปอื่น ไม่แก้ไฟล์ระบบ และไม่ปลดล็อกเฟรมเกม สิ่งที่ทำได้คือล้างแคชของแอปเอง วัดสถานะจริง และพาไปหน้าตั้งค่าที่เกี่ยวข้อง (บางรุ่นหรือบางเวอร์ชันของ iOS อาจไม่กระโดดไปหน้าที่ระบุ ระบบจะพาไปหน้าตั้งค่าของแอปแทน)")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func perform(_ rec: Recommendation) {
        switch rec.action {
        case .clearCache:
            let mb = SystemActions.clearAppCache()
            monitor.refresh()
            resultText = String(format: "ล้างแคชแอปแล้ว %.2f MB", mb)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .openSettings(let target):
            SystemActions.openSetting(target)
        case .runShortcut(let name):
            SystemActions.runShortcut(named: name)
        case .manual:
            break
        }
    }
}

struct RecRow: View {
    let rec: Recommendation
    let onAction: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: rec.state.icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(rec.state.color)
                .frame(width: 20)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(rec.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(rec.detail)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            if !rec.isManual {
                Button(action: onAction) {
                    Text(rec.actionTitle)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(rec.state.color)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            } else if rec.settingsTarget != nil {
                Button(action: onAction) {
                    Text(rec.actionTitle)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Theme.cyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.cyan.opacity(0.12))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
