import Foundation
import UIKit
import SwiftUI

@MainActor
final class GameModeManager: ObservableObject {
    @Published var isActive = false
    @Published var startedAt: Date?
    @Published var steps: [GameStep] = []
    @Published var isStarting = false
    @Published var showSession = false
    @Published var summary: OptimizationReport?

    static let startShortcutName = "FPS Game Mode"
    static let endShortcutName = "FPS Game Mode Off"

    private var startScore = 0
    private var lastFreedMB: Double = 0

    // MARK: - Start

    func start(monitor: DeviceMonitor, store: ReportStore) {
        if isActive || isStarting {
            showSession = true
            return
        }
        isStarting = true
        summary = nil
        steps = []
        showSession = true
        monitor.refresh()
        monitor.ping()
        Task { @MainActor in
            await self.runStartSequence(monitor: monitor, store: store)
        }
    }

    private func runStartSequence(monitor: DeviceMonitor, store: ReportStore) async {
        monitor.refresh()
        let before = OptimizationEngine.score(for: monitor)
        startScore = before

        // 1. Game Focus (optional, only when the user turned on Shortcut automation)
        let shortcutsOK = SystemActions.shortcutsInstalled
        let autoRun = SystemActions.shortcutAutoRunEnabled
        let focusLaunched = autoRun ? SystemActions.runShortcutIfEnabled(named: GameModeManager.startShortcutName) : false
        let focusDetail: String
        if focusLaunched {
            focusDetail = "ส่งคำสั่ง Shortcut \"\(GameModeManager.startShortcutName)\" แล้ว ถ้าสร้าง Shortcut นี้ไว้ ระบบจะเปิดโฟกัสเกมให้อัตโนมัติ"
        } else if !autoRun {
            focusDetail = "ไม่ได้เปิดใช้ Shortcut อัตโนมัติ แอปจึงไม่เด้งออกไปแอปอื่น เปิดโฟกัสเกมเองจาก Control Center ถ้าจะให้แอปสั่ง Shortcut ให้เปิดสวิตช์ในแท็บคู่มือก่อน"
        } else if shortcutsOK {
            focusDetail = "ไม่ได้ส่งคำสั่ง Shortcut \"\(GameModeManager.startShortcutName)\" ตรวจว่าสร้าง Shortcut ชื่อนี้ไว้แล้ว หรือปิดสวิตช์ Shortcut อัตโนมัติในแท็บคู่มือ"
        } else {
            focusDetail = "ไม่พบแอป Shortcuts บนเครื่องนี้ เปิดโฟกัสเกมด้วยตนเองจาก Control Center"
        }
        await add(GameStep(
            id: "focus",
            title: "โฟกัสสำหรับเล่นเกม",
            detail: focusDetail,
            state: focusLaunched ? .info : .manual,
            action: nil,
            actionTitle: nil
        ), delay: 420)

        // 2. Notifications
        monitor.refreshNotificationStatus()
        await sleep(150)
        let notifDetail: String
        if monitor.notificationsAllowed {
            notifDetail = "สถานะแจ้งเตือน: \(monitor.notificationStatus) ระหว่างเล่นแนะนำเปิดโฟกัสเกมเพื่อปิดเสียงและการแจ้งเตือน"
        } else {
            notifDetail = "สถานะแจ้งเตือน: \(monitor.notificationStatus) เปิดโฟกัสเกมเพื่อปิดการแจ้งเตือนระหว่างเล่นเกม"
        }
        await add(GameStep(
            id: "notifications",
            title: "การแจ้งเตือน",
            detail: notifDetail,
            state: monitor.notificationsAllowed ? .ok : .info,
            action: .openSettings(.notifications),
            actionTitle: "ตั้งค่า"
        ), delay: 360)

        // 3. Battery
        let batteryStep: GameStep
        if monitor.batteryLevel < 20 && !monitor.isCharging {
            batteryStep = GameStep(
                id: "battery",
                title: "แบตเตอรี่",
                detail: "เหลือ \(monitor.batteryLevel)% (\(monitor.batteryStateText)) ควรชาร์จก่อนเล่น ไม่งั้นระบบอาจลดประสิทธิภาพ",
                state: .warn,
                action: .openSettings(.battery),
                actionTitle: "ตั้งค่า"
            )
        } else if monitor.isCharging {
            batteryStep = GameStep(
                id: "battery",
                title: "แบตเตอรี่",
                detail: "\(monitor.batteryLevel)% · \(monitor.batteryStateText) ระวังความร้อนสะสมถ้าเล่นระหว่างชาร์จ",
                state: .info,
                action: nil,
                actionTitle: nil
            )
        } else {
            batteryStep = GameStep(
                id: "battery",
                title: "แบตเตอรี่",
                detail: "\(monitor.batteryLevel)% · \(monitor.batteryStateText) พร้อมเล่น",
                state: .ok,
                action: nil,
                actionTitle: nil
            )
        }
        await add(batteryStep, delay: 420)

        // 4. Low Power Mode
        await add(GameStep(
            id: "lowpower",
            title: "โหมดประหยัดพลังงาน",
            detail: monitor.lowPowerMode
                ? "เปิดอยู่ ระบบจะจำกัด Hz จอและลดพลังงาน ควรปิดก่อนเล่น"
                : "ปิดอยู่ ดีแล้ว",
            state: monitor.lowPowerMode ? .warn : .ok,
            action: monitor.lowPowerMode ? .openSettings(.lowPower) : nil,
            actionTitle: "ตั้งค่า"
        ), delay: 420)

        // 5. Storage
        let storageDetail: String
        if monitor.storageFreeGB < 3 {
            storageDetail = String(format: "เหลือ %.1f GB น้อยกว่า 3 GB ควรเพิ่มพื้นที่ว่างก่อนเล่น", monitor.storageFreeGB)
        } else {
            storageDetail = String(format: "เหลือ %.1f GB จาก %.0f GB เพียงพอ", monitor.storageFreeGB, monitor.storageTotalGB)
        }
        await add(GameStep(
            id: "storage",
            title: "พื้นที่จัดเก็บ",
            detail: storageDetail,
            state: monitor.storageFreeGB < 3 ? .warn : .ok,
            action: monitor.storageFreeGB < 3 ? .openSettings(.storage) : nil,
            actionTitle: "จัดการ"
        ), delay: 420)

        // 6. Network
        if monitor.pingMs == nil {
            await sleep(900)
        }
        let netStep: GameStep
        if !monitor.networkConnected {
            netStep = GameStep(
                id: "network",
                title: "การเชื่อมต่ออินเทอร์เน็ต",
                detail: "ออฟไลน์อยู่ เกมออนไลน์จะเล่นไม่ได้",
                state: .critical,
                action: .openSettings(.wifi),
                actionTitle: "ตั้งค่า"
            )
        } else if let ping = monitor.pingMs {
            let netState: CheckState
            if ping > 150 {
                netState = .warn
            } else if ping > 80 {
                netState = .info
            } else {
                netState = .ok
            }
            netStep = GameStep(
                id: "network",
                title: "การเชื่อมต่ออินเทอร์เน็ต",
                detail: String(format: "เชื่อมต่อ %@ อยู่ · เวลาเชื่อมต่อ %.0f ms", monitor.networkType, ping),
                state: netState,
                action: ping > 150 ? .openSettings(.wifi) : nil,
                actionTitle: "ตั้งค่า"
            )
        } else {
            netStep = GameStep(
                id: "network",
                title: "การเชื่อมต่ออินเทอร์เน็ต",
                detail: "เชื่อมต่อ \(monitor.networkType) อยู่ (วัดค่า ping ไม่สำเร็จ)",
                state: .info,
                action: nil,
                actionTitle: nil
            )
        }
        await add(netStep, delay: 420)

        // 7. Thermal
        let heatDetail: String
        let heatState: CheckState
        switch monitor.thermalState {
        case .nominal:
            heatDetail = "อุณหภูมิปกติ ไม่พบความเสี่ยงร้อนสะสม"
            heatState = .ok
        case .fair:
            heatDetail = "เริ่มอุ่น ถอดเคสและลดความสว่างจอ"
            heatState = .warn
        case .serious:
            heatDetail = "เครื่องร้อน เกมจะลดเฟรมเอง ควรพักเครื่องก่อนเล่น"
            heatState = .warn
        case .critical:
            heatDetail = "ร้อนมาก หยุดเล่นและพักเครื่องทันที"
            heatState = .critical
        @unknown default:
            heatDetail = "ไม่ทราบสถานะความร้อน"
            heatState = .info
        }
        await add(GameStep(
            id: "thermal",
            title: "ความร้อนเครื่อง",
            detail: heatDetail,
            state: heatState,
            action: nil,
            actionTitle: nil
        ), delay: 420)

        // 8. Real changes: idle timer + app cache
        let freed = SystemActions.clearAppCache()
        lastFreedMB = freed
        UIApplication.shared.isIdleTimerDisabled = true
        let appliedDetail = String(format: "ล้างแคชแอป %.2f MB และปิดการล็อกหน้าจออัตโนมัติ (กันจอดับระหว่างเล่น)", freed)
        await add(GameStep(
            id: "applied",
            title: "สิ่งที่ระบบปรับให้แล้ว",
            detail: appliedDetail,
            state: .ok,
            action: nil,
            actionTitle: nil
        ), delay: 350)

        monitor.refresh()
        let after = OptimizationEngine.score(for: monitor)

        var changed: [String] = [
            String(format: "ล้างแคชแอป %.2f MB", freed),
            "ปิดการล็อกหน้าจออัตโนมัติระหว่าง Game Mode"
        ]
        if focusLaunched {
            changed.append("ส่งคำสั่ง Shortcut \"\(GameModeManager.startShortcutName)\" (โฟกัสเกม)")
        }
        let manual = steps
            .filter { $0.state != .ok && $0.state != .info }
            .map { "\($0.title): \($0.detail)" }

        let report = OptimizationReport(
            title: "เริ่ม Game Mode",
            scoreBefore: before,
            scoreAfter: after,
            freedMB: freed,
            checked: steps.map { ReportLine(title: $0.title, detail: $0.detail, state: $0.state) },
            changed: changed,
            manual: manual
        )
        store.add(report)

        isStarting = false
        isActive = true
        startedAt = Date()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    // MARK: - Finish

    func finish(monitor: DeviceMonitor, store: ReportStore) {
        guard isActive else {
            showSession = false
            return
        }
        UIApplication.shared.isIdleTimerDisabled = false

        var changed: [String] = ["คืนค่าการล็อกหน้าจออัตโนมัติเป็นปกติแล้ว"]
        if SystemActions.runShortcutIfEnabled(named: GameModeManager.endShortcutName) {
            changed.append("ส่งคำสั่ง Shortcut \"\(GameModeManager.endShortcutName)\" เพื่อปิดโฟกัส (ถ้าสร้างไว้)")
        }

        let duration = startedAt.map { Date().timeIntervalSince($0) } ?? 0
        monitor.refresh()
        let after = OptimizationEngine.score(for: monitor)

        let manual: [String] = [
            "ปัดลงจากมุมขวาบน แล้วแตะโฟกัสเกมเพื่อปิดโฟกัสด้วยตนเอง (ถ้ายังเปิดอยู่)",
            "ถ้าเครื่องร้อน ให้ถอดเคสและพักเครื่องก่อนเล่นรอบต่อไป"
        ]

        let report = OptimizationReport(
            title: "จบ Game Mode · เล่น \(TimeText.duration(duration))",
            scoreBefore: startScore,
            scoreAfter: after,
            freedMB: lastFreedMB,
            checked: steps.map { ReportLine(title: $0.title, detail: $0.detail, state: $0.state) },
            changed: changed,
            manual: manual
        )
        summary = report
        store.add(report)

        isActive = false
        startedAt = nil
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func dismissSession() {
        showSession = false
        if !isActive {
            summary = nil
        }
    }

    // MARK: - Helpers

    private func add(_ step: GameStep, delay: UInt64) async {
        await sleep(delay)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
            steps.append(step)
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func sleep(_ milliseconds: UInt64) async {
        try? await Task<Never, Never>.sleep(nanoseconds: milliseconds * 1_000_000)
    }
}
