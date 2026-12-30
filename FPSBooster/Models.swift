import SwiftUI
import UIKit

enum CheckState: String, Codable {
    case ok
    case info
    case warn
    case critical
    case manual

    var color: Color {
        switch self {
        case .ok: return Theme.green
        case .info: return Theme.cyan
        case .warn: return Theme.warn
        case .critical: return Theme.danger
        case .manual: return Theme.warn
        }
    }

    var icon: String {
        switch self {
        case .ok: return "checkmark.circle.fill"
        case .info: return "info.circle.fill"
        case .warn: return "exclamationmark.triangle.fill"
        case .critical: return "xmark.octagon.fill"
        case .manual: return "hand.raised.fill"
        }
    }

    var label: String {
        switch self {
        case .ok: return "ผ่าน"
        case .info: return "ข้อมูล"
        case .warn: return "ควรปรับ"
        case .critical: return "ต้องแก้"
        case .manual: return "ทำเอง"
        }
    }
}

enum SettingTarget: String, Codable, Hashable {
    case lowPower
    case battery
    case backgroundRefresh
    case motion
    case notifications
    case wifi
    case focus
    case display
    case storage
    case appSettings

    var title: String {
        switch self {
        case .lowPower, .battery: return "แบตเตอรี่"
        case .backgroundRefresh: return "General > Background App Refresh"
        case .motion: return "Accessibility > Motion"
        case .notifications: return "Notifications"
        case .wifi: return "Wi-Fi"
        case .focus: return "Focus"
        case .display: return "Display & Brightness"
        case .storage: return "General > iPhone Storage"
        case .appSettings: return "ตั้งค่าแอป FPS Booster"
        }
    }

    /// จุดหมายปลายทางที่ลองเปิดตามลำดับ สุดท้ายจะเปิดหน้าตั้งค่าของแอปนี้เสมอ
    var urls: [String] {
        switch self {
        case .lowPower:
            return ["App-prefs:root=BATTERY_USAGE", "App-prefs:root=BATTERY"]
        case .battery:
            return ["App-prefs:root=BATTERY_USAGE", "App-prefs:root=BATTERY"]
        case .backgroundRefresh:
            return ["App-prefs:root=GENERAL&path=BACKGROUND_APP_REFRESH", "App-prefs:root=GENERAL"]
        case .motion:
            return ["App-prefs:root=ACCESSIBILITY&path=MOTION", "App-prefs:root=ACCESSIBILITY"]
        case .notifications:
            return ["App-prefs:root=NOTIFICATIONS_ID", UIApplication.openSettingsURLString]
        case .wifi:
            return ["App-prefs:root=WIFI"]
        case .focus:
            return ["App-prefs:root=DO_NOT_DISTURB", "App-prefs:root=FOCUS"]
        case .display:
            return ["App-prefs:root=DISPLAY"]
        case .storage:
            return ["App-prefs:root=CASTLE&path=STORAGE_AND_BACKUP", "App-prefs:root=GENERAL&path=STORAGE_AND_BACKUP", "App-prefs:root=GENERAL"]
        case .appSettings:
            return [UIApplication.openSettingsURLString]
        }
    }
}

enum ActionKind {
    case clearCache
    case openSettings(SettingTarget)
    case runShortcut(String)
    case manual
}

enum OptimizationCategory: String, CaseIterable, Identifiable {
    case performance
    case battery
    case network
    case thermal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .performance: return "Performance"
        case .battery: return "Battery Optimization"
        case .network: return "Gaming Network"
        case .thermal: return "Thermal Protection"
        }
    }

    var shortTitle: String {
        switch self {
        case .performance: return "ประสิทธิภาพ"
        case .battery: return "แบตเตอรี่"
        case .network: return "เครือข่ายเกม"
        case .thermal: return "ความร้อน"
        }
    }

    var subtitle: String {
        switch self {
        case .performance: return "ความลื่นไหล การตั้งค่า และพื้นที่จัดเก็บ"
        case .battery: return "พลังงาน แบตเตอรี่ และโหมดประหยัด"
        case .network: return "คุณภาพเครือข่าย ค่า ping และความเสถียร"
        case .thermal: return "ป้องกันความร้อนสะสมและลดการลดเฟรม"
        }
    }

    var icon: String {
        switch self {
        case .performance: return "speedometer"
        case .battery: return "battery.75"
        case .network: return "wifi"
        case .thermal: return "thermometer.medium"
        }
    }

    var tint: Color {
        switch self {
        case .performance: return Theme.cyan
        case .battery: return Theme.green
        case .network: return Theme.neonBlue
        case .thermal: return Theme.warn
        }
    }
}

struct Recommendation: Identifiable {
    let id: String
    let category: OptimizationCategory
    let title: String
    let detail: String
    let state: CheckState
    let actionTitle: String
    let action: ActionKind

    var needsAttention: Bool {
        state == .warn || state == .critical
    }

    var isManual: Bool {
        if case .manual = action { return true }
        return false
    }

    var settingsTarget: SettingTarget? {
        if case .openSettings(let target) = action { return target }
        return nil
    }
}

struct GameStep: Identifiable {
    let id: String
    let title: String
    let detail: String
    let state: CheckState
    let action: ActionKind?
    let actionTitle: String?
}

struct ReportLine: Identifiable, Codable {
    let id: UUID
    let title: String
    let detail: String
    let stateRaw: String

    init(id: UUID = UUID(), title: String, detail: String, state: CheckState) {
        self.id = id
        self.title = title
        self.detail = detail
        self.stateRaw = state.rawValue
    }

    var state: CheckState {
        CheckState(rawValue: stateRaw) ?? .info
    }
}

struct OptimizationReport: Identifiable, Codable {
    let id: UUID
    let date: Date
    let title: String
    let scoreBefore: Int
    let scoreAfter: Int
    let freedMB: Double
    let checked: [ReportLine]
    let changed: [String]
    let manual: [String]

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        title: String,
        scoreBefore: Int,
        scoreAfter: Int,
        freedMB: Double,
        checked: [ReportLine],
        changed: [String],
        manual: [String]
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.scoreBefore = scoreBefore
        self.scoreAfter = scoreAfter
        self.freedMB = freedMB
        self.checked = checked
        self.changed = changed
        self.manual = manual
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case dashboard
    case optimize
    case report
    case guide

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "หน้าหลัก"
        case .optimize: return "Optimize"
        case .report: return "รายงาน"
        case .guide: return "คู่มือ"
        }
    }

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .optimize: return "wand.and.stars"
        case .report: return "doc.text.fill"
        case .guide: return "book.fill"
        }
    }
}

enum TimeText {
    static func clock(from start: Date, to now: Date) -> String {
        let total = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        if total >= 60 {
            return "\(total / 60) นาที \(total % 60) วินาที"
        }
        return "\(total) วินาที"
    }
}
