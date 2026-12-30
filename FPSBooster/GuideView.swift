import SwiftUI

struct GuideView: View {
    @EnvironmentObject var monitor: DeviceMonitor
    @AppStorage("fpsbooster.shortcutAutoRun") private var shortcutAutoRun = false

    private let canDo: [String] = [
        "ล้างแคชและไฟล์ชั่วคราวของแอป FPS Booster เอง พร้อมรายงาน MB ที่ล้างได้จริง",
        "ปิดการล็อกหน้าจออัตโนมัติระหว่าง Game Mode และคืนค่าเมื่อจบ",
        "ส่งคำสั่งเปิด/ปิดโฟกัสผ่าน Shortcut ที่คุณสร้างชื่อ \"FPS Game Mode\" และ \"FPS Game Mode Off\" (ปิดไว้เป็นค่าเริ่มต้น เปิดได้ในแท็บคู่มือ)",
        "พาไปหน้าตั้งค่า iOS ที่เกี่ยวข้อง (เช่น แบตเตอรี่, Background App Refresh, Motion, Wi-Fi) แล้วแต่รุ่น iOS",
        "วัดสถานะจริง: อัตรารีเฟรชหน้าจอ, แบตเตอรี่, ความร้อน, RAM ที่แอปใช้, พื้นที่ว่าง, เครือข่าย, ping และสถานะแจ้งเตือน",
        "เก็บรายงานผลไว้ดูย้อนหลังในแท็บรายงาน"
    ]

    private let cannotDo: [String] = [
        "ปิดแอปอื่นหรือคืน RAM ให้เกม — iOS ไม่อนุญาตให้แอปในแซนด์บ็อกซ์ทำ",
        "เพิ่ม FPS เกินกว่าที่เกมและฮาร์ดแวร์ทำได้ หรือปลดล็อกเฟรมในเกม",
        "ปิดบริการระบบ แก้ไฟล์ระบบ หรือ jailbreak",
        "เปิด/ปิดโฟกัสเองโดยตรง — ต้องผ่าน Shortcut ที่คุณสร้าง (iOS ไม่มี API ให้แอปสลับโฟกัส)",
        "ตัวเลข Hz ที่แสดงคืออัตรารีเฟรชของหน้าจอแอปนี้ ไม่ใช่ FPS ของเกม (iOS ไม่ให้แอปอื่นอ่าน FPS ของเกม)"
    ]

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    bulletCard(
                        title: "สิ่งที่แอปนี้ทำได้จริง",
                        subtitle: "ทำงานในเครื่อง ไม่มีเซิร์ฟเวอร์",
                        icon: "checkmark.seal.fill",
                        color: Theme.green,
                        items: canDo
                    )
                    bulletCard(
                        title: "สิ่งที่แอปทำแทนไม่ได้",
                        subtitle: "ข้อจำกัดของ iOS ปกติ (ไม่เจลเบรก)",
                        icon: "hand.raised.fill",
                        color: Theme.warn,
                        items: cannotDo
                    )
                    shortcutCard
                    settingsCard
                    esignCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("คู่มือและข้อจำกัด")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text("ทุกอย่างทำงานในเครื่องนี้ ไม่มีเซิร์ฟเวอร์ ไม่ใช้ API ส่วนตัว ไม่แก้ไฟล์ระบบ")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.textDim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func bulletCard(title: String, subtitle: String, icon: String, color: Color, items: [String]) -> some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .foregroundColor(color)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                        Text(subtitle)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Theme.textDim)
                    }
                }
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(color)
                            .frame(width: 5, height: 5)
                            .padding(.top, 6)
                        Text(item)
                            .font(.system(size: 12))
                            .foregroundColor(Color.white.opacity(0.86))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var shortcutCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "moon.fill")
                        .foregroundColor(Theme.violet)
                    Text("โฟกัสเกมผ่าน Shortcut (ไม่บังคับ)")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                stepRow(1, "เปิดแอป Shortcuts แล้วสร้าง Shortcut ใหม่ ตั้งชื่อว่า \"FPS Game Mode\"")
                stepRow(2, "เพิ่มแอ็กชัน \"ตั้งโฟกัส\" (Set Focus) เลือกโฟกัสที่ต้องการ แล้วตั้งเป็น \"เปิดจนกว่าจะปิด\"")
                stepRow(3, "สร้าง Shortcut อีกอันชื่อ \"FPS Game Mode Off\" เพิ่มแอ็กชัน \"ตั้งโฟกัส\" แล้วตั้งเป็น \"ปิด\"")
                stepRow(4, "กลับมาที่แอปนี้ เปิดสวิตช์ด้านล่าง แล้วกด START GAME MODE ระบบจะส่งคำสั่งเริ่มโฟกัส และส่งคำสั่งปิดเมื่อกด END")
                Toggle(isOn: $shortcutAutoRun) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ให้แอปสั่ง Shortcut อัตโนมัติ")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                        Text(shortcutAutoRun ? "เปิดอยู่ แอปจะเด้งไปแอป Shortcuts ตอน START และ END" : "ปิดอยู่ (ค่าเริ่มต้น) Game Mode ทำงานในแอปโดยไม่เด้งออกไปแอปอื่น")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textDim)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(Theme.cyan)
                if shortcutAutoRun {
                    Button {
                        SystemActions.runShortcut(named: GameModeManager.startShortcutName)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.circle.fill")
                            Text("ทดสอบ FPS Game Mode")
                        }
                    }
                    .buttonStyle(GhostButtonStyle(color: Theme.cyan))
                    Button {
                        SystemActions.runShortcut(named: GameModeManager.endShortcutName)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "stop.circle.fill")
                            Text("ทดสอบ FPS Game Mode Off")
                        }
                    }
                    .buttonStyle(GhostButtonStyle(color: Theme.cyan))
                    Text("ถ้ายังไม่มี Shortcut ชื่อนี้ iOS จะขึ้น \"ไม่พบคำสั่งลัด\" ให้ปิดสวิตช์นี้ก่อน")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.warn)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("ถ้าปิดสวิตช์นี้ แอปจะไม่เปิดแอป Shortcuts เลย ให้เปิดโฟกัสเกมเองจาก Control Center")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var settingsCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "gearshape.fill")
                        .foregroundColor(Theme.cyan)
                    Text("การเปิดหน้าตั้งค่าจากแอป")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                Text("แอปใช้การเปิดลิงก์ตั้งค่าของ iOS ซึ่งบางรุ่นหรือบางเวอร์ชันอาจไม่กระโดดไปหน้าที่ระบุ ระบบจะลองหลายเส้นทางก่อน แล้วจึงพาไปหน้าตั้งค่าของแอป FPS Booster แทน ถ้าไม่ตรงให้ทำตามขั้นตอนในรายการนั้น ๆ ได้เลย")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    SystemActions.openOwnSettings()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "gearshape.2.fill")
                        Text("เปิดหน้าตั้งค่าของแอปนี้")
                    }
                }
                .buttonStyle(GhostButtonStyle(color: Theme.cyan))
            }
        }
    }

    private var esignCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundColor(Theme.green)
                    Text("ติดตั้งผ่าน ESign")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                stepRow(1, "เปิดลิงก์ GitHub Release ของ IPA ใน Safari แล้วกด Download (ได้ไฟล์ FPSBooster-unsigned.ipa)")
                stepRow(2, "แตะไฟล์ในแอป Files แล้วเลือก Share > ESign หรือเปิด ESign แล้วกดนำเข้าไฟล์")
                stepRow(3, "ใน ESign แตะไฟล์ IPA > Sign (เซ็นชื่อ) ด้วย Apple ID ของคุณ แล้วกดติดตั้ง")
                stepRow(4, "ครั้งแรกที่เปิดแอป: ไปที่ Settings > General > VPN & Device Management > เชื่อใจใบรับรอง")
                stepRow(5, "บัญชีฟรีต้องเซ็นใหม่ทุก 7 วัน")
            }
        }
    }

    private var aboutCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("FPS Booster v2.0")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("อุปกรณ์: \(monitor.deviceModel) · iOS \(monitor.iosVersion)")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textDim)
                Text("แอปไม่ส่งข้อมูลออกไปที่ใด ทำงานออฟไลน์ได้ทั้งหมด")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textDim)
            }
        }
    }

    private func stepRow(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(Color(hex: 0x031018))
                .frame(width: 22, height: 22)
                .background(Theme.cyan)
                .clipShape(Circle())
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color.white.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
