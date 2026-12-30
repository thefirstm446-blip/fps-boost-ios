import Foundation
import UIKit

enum CheckState {
    case ok
    case warn
    case manual
}

struct BoostCheck: Identifiable {
    let id: String
    let title: String
    let detail: String
    let state: CheckState
    let action: SettingTarget?
}

enum BoostLogic {
    static func checks(for m: DeviceMonitor) -> [BoostCheck] {
        var list: [BoostCheck] = []

        list.append(BoostCheck(
            id: "lowpower",
            title: "ปิดโหมดประหยัดพลังงาน",
            detail: "โหมดนี้จำกัดความลื่นของจอ ProMotion และลดพลังงาน ควรปิดก่อนเล่น",
            state: m.lowPowerMode ? .warn : .ok,
            action: .lowPower
        ))

        let bgOn = m.backgroundRefresh == UIBackgroundRefreshStatus.available.rawValue
        list.append(BoostCheck(
            id: "background",
            title: "ปิด Background App Refresh",
            detail: "ลดแอปที่ตื่นมาทำงานเบื้องหลังระหว่างเล่นเกม",
            state: bgOn ? .warn : .ok,
            action: .backgroundRefresh
        ))

        let motionOn = m.reduceMotion || m.reduceTransparency
        list.append(BoostCheck(
            id: "motion",
            title: "ปิด Reduce Motion และ Reduce Transparency",
            detail: "ลดงานกราฟิกของระบบ ช่วยลดภาระ GPU",
            state: motionOn ? .warn : .ok,
            action: .motion
        ))

        list.append(BoostCheck(
            id: "thermal",
            title: "อุณหภูมิเครื่องปกติ",
            detail: "ความร้อนสูงทำให้เกมลดเฟรมเอง ถ้าร้อนให้ถอดเคสหรือพักเครื่องก่อนเล่น",
            state: m.thermalLevel == 0 ? .ok : .warn,
            action: nil
        ))

        list.append(BoostCheck(
            id: "storage",
            title: "พื้นที่ว่างมากกว่า 2 GB",
            detail: "พื้นที่เหลือน้อยทำให้ระบบและเกมโหลดช้าลง",
            state: m.storageFreeGB >= 2 ? .ok : .warn,
            action: nil
        ))

        list.append(BoostCheck(
            id: "apps",
            title: "ปิดแอปอื่นก่อนเล่นเกม",
            detail: "ปัดขึ้นจากขอบล่างของจอ แล้วปัดแอปอื่นขึ้นเพื่อปิด",
            state: .manual,
            action: nil
        ))

        return list
    }

    static func readiness(for m: DeviceMonitor) -> Int {
        var score = 100
        if m.lowPowerMode { score -= 15 }
        if m.backgroundRefresh == UIBackgroundRefreshStatus.available.rawValue { score -= 15 }
        if m.reduceMotion || m.reduceTransparency { score -= 10 }
        if m.thermalLevel > 0 { score -= 20 }
        if m.thermalLevel >= 2 { score -= 10 }
        if m.storageFreeGB < 2 { score -= 10 }
        return max(0, min(100, score))
    }
}
