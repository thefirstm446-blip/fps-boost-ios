import Foundation

enum OptimizationEngine {
    // MARK: - Readiness score (0-100)

    static func score(for m: DeviceMonitor) -> Int {
        var score = 100
        if m.lowPowerMode { score -= 18 }
        if m.backgroundRefreshOn { score -= 10 }
        if !m.reduceMotion || !m.reduceTransparency { score -= 6 }
        if m.appCacheMB > 10 { score -= 5 }
        if m.thermalLevel == 1 { score -= 12 }
        if m.thermalLevel == 2 { score -= 25 }
        if m.thermalLevel >= 3 { score -= 40 }
        if m.storageFreeGB < 2 {
            score -= 10
        } else if m.storageFreeGB < 5 {
            score -= 4
        }
        if m.batteryLevel < 20 && !m.isCharging { score -= 10 }
        if !m.networkConnected {
            score -= 8
        } else if let ping = m.pingMs, ping > 150 {
            score -= 5
        }
        if m.screenBrightness > 0.8 { score -= 4 }
        return max(0, min(100, score))
    }

    static func scoreCaption(_ score: Int) -> String {
        if score >= 85 { return "พร้อมเล่นเกมมาก" }
        if score >= 65 { return "พอใช้ ปรับอีกนิดจะดีขึ้น" }
        if score >= 40 { return "ควรปรับก่อนเล่น" }
        return "ยังไม่พร้อม ควรจัดการก่อน"
    }

    // MARK: - Recommendations

    static func recommendations(for m: DeviceMonitor) -> [Recommendation] {
        var list: [Recommendation] = []

        // ---------- Performance ----------
        list.append(Recommendation(
            id: "perf_cache",
            category: .performance,
            title: "ล้างแคชและไฟล์ชั่วคราวของแอป",
            detail: m.appCacheMB > 0.05
                ? String(format: "แอปนี้มีไฟล์แคช %.2f MB ล้างได้ทันที (ไม่แตะข้อมูลแอปอื่น)", m.appCacheMB)
                : "ไม่พบไฟล์แคชค้างในแอปนี้",
            state: m.appCacheMB > 10 ? .warn : .ok,
            actionTitle: "ล้างแคช",
            action: .clearCache
        ))

        list.append(Recommendation(
            id: "perf_bgrefresh",
            category: .performance,
            title: "ปิด Background App Refresh",
            detail: m.backgroundRefreshOn
                ? "ตอนนี้เปิดอยู่ แอปอื่นอาจตื่นมาทำงานเบื้องหลังระหว่างเล่นเกม"
                : "ปิดอยู่แล้ว ช่วยลดงานเบื้องหลัง",
            state: m.backgroundRefreshOn ? .warn : .ok,
            actionTitle: "ตั้งค่า",
            action: .openSettings(.backgroundRefresh)
        ))

        let reduceOn = m.reduceMotion && m.reduceTransparency
        list.append(Recommendation(
            id: "perf_motion",
            category: .performance,
            title: "เปิด Reduce Motion และ Reduce Transparency",
            detail: reduceOn
                ? "เปิดทั้งสองอย่างแล้ว ช่วยลดงานกราฟิกของระบบ"
                : "Reduce Motion: \(m.reduceMotion ? "เปิด" : "ปิด") · Reduce Transparency: \(m.reduceTransparency ? "เปิด" : "ปิด") เปิดทั้งสองอย่างเพื่อลดงาน GPU",
            state: reduceOn ? .ok : .warn,
            actionTitle: "ตั้งค่า",
            action: .openSettings(.motion)
        ))

        list.append(Recommendation(
            id: "perf_storage",
            category: .performance,
            title: "เหลือพื้นที่ว่างอย่างน้อย 3 GB",
            detail: m.storageFreeGB < 3
                ? String(format: "เหลือ %.1f GB น้อยกว่าเกณฑ์ เกมและระบบอาจโหลดช้าลง", m.storageFreeGB)
                : String(format: "เหลือ %.1f GB จาก %.0f GB เพียงพอ", m.storageFreeGB, m.storageTotalGB),
            state: m.storageFreeGB < 3 ? .warn : .ok,
            actionTitle: "จัดการ",
            action: .openSettings(.storage)
        ))

        list.append(Recommendation(
            id: "perf_apps",
            category: .performance,
            title: "ปิดแอปอื่นก่อนเล่นเกม",
            detail: "ปัดขึ้นจากขอบล่างของจอแล้วปัดแอปอื่นขึ้นเพื่อปิด ถ้าเล่นนานให้รีสตาร์ตเครื่องก่อนเล่นรอบใหญ่",
            state: .manual,
            actionTitle: "ทำเอง",
            action: .manual
        ))

        // ---------- Battery ----------
        list.append(Recommendation(
            id: "batt_lowpower",
            category: .battery,
            title: "ปิดโหมดประหยัดพลังงานก่อนเล่น",
            detail: m.lowPowerMode
                ? "เปิดอยู่ ระบบจะจำกัด Hz จอและลดพลังงาน ทำให้เกมไม่ลื่น ควรปิดก่อนเล่น"
                : "ปิดอยู่แล้ว ดีสำหรับการเล่นเกม",
            state: m.lowPowerMode ? .warn : .ok,
            actionTitle: "ตั้งค่า",
            action: .openSettings(.lowPower)
        ))

        let batteryRec: Recommendation
        if m.batteryLevel < 20 && !m.isCharging {
            batteryRec = Recommendation(
                id: "batt_level",
                category: .battery,
                title: "แบตเตอรี่ต่ำกว่า 20%",
                detail: "เหลือ \(m.batteryLevel)% (\(m.batteryStateText)) ควรชาร์จก่อนเล่น ไม่งั้นระบบอาจลดประสิทธิภาพ",
                state: .critical,
                actionTitle: "ตั้งค่า",
                action: .openSettings(.battery)
            )
        } else if m.isCharging {
            batteryRec = Recommendation(
                id: "batt_level",
                category: .battery,
                title: "กำลังชาร์จระหว่างเล่น",
                detail: "แบต \(m.batteryLevel)% · \(m.batteryStateText) การชาร์จทำให้เครื่องร้อนขึ้น ระวังความร้อนสะสม",
                state: .info,
                actionTitle: "ตั้งค่า",
                action: .openSettings(.battery)
            )
        } else {
            batteryRec = Recommendation(
                id: "batt_level",
                category: .battery,
                title: "ระดับแบตเตอรี่พร้อมเล่น",
                detail: "เหลือ \(m.batteryLevel)% (\(m.batteryStateText))",
                state: .ok,
                actionTitle: "ตั้งค่า",
                action: .openSettings(.battery)
            )
        }
        list.append(batteryRec)

        let brightnessHigh = m.screenBrightness > 0.75
        list.append(Recommendation(
            id: "batt_brightness",
            category: .battery,
            title: "ลดความสว่างหน้าจอ",
            detail: brightnessHigh
                ? "ความสว่างตอนนี้ \(Int(m.screenBrightness * 100))% สูง ใช้พลังงานและเพิ่มความร้อน ลดลงเหลือประมาณ 40-50% ระหว่างเล่น"
                : "ความสว่าง \(Int(m.screenBrightness * 100))% อยู่ในระดับที่เหมาะกับการเล่นเกม",
            state: brightnessHigh ? .warn : .ok,
            actionTitle: "ตั้งค่า",
            action: .openSettings(.display)
        ))

        list.append(Recommendation(
            id: "batt_health",
            category: .battery,
            title: "ตรวจ Battery Health",
            detail: "ไปที่ Settings > Battery > Battery Health & Charging ถ้า Maximum Capacity ต่ำกว่า 80% แบตเสื่อมจะทำให้เล่นเกมสะดุด",
            state: .manual,
            actionTitle: "ตั้งค่า",
            action: .openSettings(.battery)
        ))

        // ---------- Network ----------
        let netRec: Recommendation
        if !m.networkConnected {
            netRec = Recommendation(
                id: "net_connect",
                category: .network,
                title: "ยังไม่เชื่อมต่ออินเทอร์เน็ต",
                detail: "ออฟไลน์อยู่ เกมออนไลน์จะเล่นไม่ได้ เปิด Wi-Fi หรือ cellular แล้วลองใหม่",
                state: .critical,
                actionTitle: "ตั้งค่า",
                action: .openSettings(.wifi)
            )
        } else {
            netRec = Recommendation(
                id: "net_connect",
                category: .network,
                title: "เชื่อมต่อเครือข่ายอยู่",
                detail: "เชื่อมต่อผ่าน \(m.networkType)\(m.isExpensive ? " (โหมดประหยัดข้อมูล)" : "")",
                state: .ok,
                actionTitle: "ตั้งค่า",
                action: .openSettings(.wifi)
            )
        }
        list.append(netRec)

        let pingRec: Recommendation
        if let ping = m.pingMs {
            if ping > 150 {
                pingRec = Recommendation(
                    id: "net_ping",
                    category: .network,
                    title: "ค่า ping สูง",
                    detail: String(format: "เวลาเชื่อมต่อ %.0f ms สูงกว่า 150 ms เสี่ยงแลค ให้ยืนใกล้ Router หรือเปลี่ยนเป็น Wi-Fi 5 GHz", ping),
                    state: .warn,
                    actionTitle: "ตั้งค่า",
                    action: .openSettings(.wifi)
                )
            } else if ping > 80 {
                pingRec = Recommendation(
                    id: "net_ping",
                    category: .network,
                    title: "ค่า ping ปานกลาง",
                    detail: String(format: "เวลาเชื่อมต่อ %.0f ms ใช้งานได้ แต่ถ้าเล่นเกมcompetitive ควรอยู่ใกล้ Router", ping),
                    state: .info,
                    actionTitle: "ตั้งค่า",
                    action: .openSettings(.wifi)
                )
            } else {
                pingRec = Recommendation(
                    id: "net_ping",
                    category: .network,
                    title: "คุณภาพเครือข่ายดี",
                    detail: String(format: "เวลาเชื่อมต่อ %.0f ms ต่ำกว่า 80 ms ดีมากสำหรับเกมออนไลน์", ping),
                    state: .ok,
                    actionTitle: "ตั้งค่า",
                    action: .openSettings(.wifi)
                )
            }
        } else {
            pingRec = Recommendation(
                id: "net_ping",
                category: .network,
                title: "ยังไม่ได้วัดค่า ping",
                detail: "กด OPTIMIZE NOW เพื่อวัดเวลาเชื่อมต่อจริงไปยังเซิร์ฟเวอร์ทดสอบ",
                state: .info,
                actionTitle: "ตั้งค่า",
                action: .openSettings(.wifi)
            )
        }
        list.append(pingRec)

        list.append(Recommendation(
            id: "net_wifi",
            category: .network,
            title: "เลือก Wi-Fi ที่เสถียร",
            detail: "ใช้คลื่น 5 GHz ถ้าอยู่ใกล้ Router หลีกเลี่ยงเครือข่ายสาธารณะ และปิด VPN ระหว่างเล่นเกมออนไลน์",
            state: .manual,
            actionTitle: "ตั้งค่า",
            action: .openSettings(.wifi)
        ))

        // ---------- Thermal ----------
        let thermalRec: Recommendation
        switch m.thermalState {
        case .nominal:
            thermalRec = Recommendation(
                id: "therm_state",
                category: .thermal,
                title: "อุณหภูมิเครื่องปกติ",
                detail: "ระบบยังไม่แจ้งเตือนความร้อน ไม่มีการลดประสิทธิภาพจากความร้อน",
                state: .ok,
                actionTitle: "ทำเอง",
                action: .manual
            )
        case .fair:
            thermalRec = Recommendation(
                id: "therm_state",
                category: .thermal,
                title: "เครื่องเริ่มอุ่น",
                detail: "ถอดเคส ลดความสว่างจอ และเลี่ยงการชาร์จระหว่างเล่น",
                state: .warn,
                actionTitle: "ทำเอง",
                action: .manual
            )
        case .serious:
            thermalRec = Recommendation(
                id: "therm_state",
                category: .thermal,
                title: "เครื่องร้อน",
                detail: "iOS กำลังลดประสิทธิภาพ เกมจะลดเฟรมเอง ให้พักเครื่องในที่อากาศถ่ายเทก่อนเล่นต่อ",
                state: .warn,
                actionTitle: "ทำเอง",
                action: .manual
            )
        case .critical:
            thermalRec = Recommendation(
                id: "therm_state",
                category: .thermal,
                title: "เครื่องร้อนมาก",
                detail: "หยุดเล่นและพักเครื่องทันที ถอดเคส วางบนพื้นระบายความร้อน รอจนอุณหภูมิลด",
                state: .critical,
                actionTitle: "ทำเอง",
                action: .manual
            )
        @unknown default:
            thermalRec = Recommendation(
                id: "therm_state",
                category: .thermal,
                title: "ไม่ทราบสถานะความร้อน",
                detail: "iOS ไม่ได้รายงานสถานะความร้อนในขณะนี้",
                state: .info,
                actionTitle: "ทำเอง",
                action: .manual
            )
        }
        list.append(thermalRec)

        list.append(Recommendation(
            id: "therm_risk",
            category: .thermal,
            title: "ลดปัจจัยเสี่ยงร้อนสะสม",
            detail: m.thermalRisk
                ? "พบปัจจัยเสี่ยง: \(thermalRiskDetail(m)) ถอดเคสและลดความสว่างจอระหว่างเล่น"
                : "ไม่พบปัจจัยเสี่ยงร้อนสะสมในขณะนี้",
            state: m.thermalRisk ? .warn : .ok,
            actionTitle: "ทำเอง",
            action: .manual
        ))

        return list
    }

    private static func thermalRiskDetail(_ m: DeviceMonitor) -> String {
        var parts: [String] = []
        if m.thermalLevel > 0 { parts.append("เครื่องอุ่นอยู่") }
        if m.isCharging { parts.append("กำลังชาร์จ") }
        if m.lowPowerMode { parts.append("โหมดประหยัดพลังงานเปิด") }
        if m.screenBrightness > 0.7 { parts.append("ความสว่างจอสูง") }
        if m.batteryLevel >= 80 && m.isCharging { parts.append("แบตใกล้เต็มแต่ยังชาร์จต่อ") }
        return parts.joined(separator: " + ")
    }

    // MARK: - Report helpers

    static func lines(from recommendations: [Recommendation]) -> [ReportLine] {
        recommendations.map { ReportLine(title: $0.title, detail: $0.detail, state: $0.state) }
    }
}
