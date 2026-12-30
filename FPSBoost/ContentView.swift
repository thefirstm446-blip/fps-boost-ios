import SwiftUI

struct ContentView: View {
    @EnvironmentObject var monitor: DeviceMonitor
    @EnvironmentObject var booster: BoostManager
    @State private var showResult = false

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var body: some View {
        ZStack {
            background
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    fpsCard
                    boostButton
                    scoreCard
                    statGrid
                    checksCard
                    tipsCard
                    footer
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
        }
        .onAppear { monitor.refresh() }
        .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in
            monitor.refresh()
        }
        .onChange(of: booster.lastBoostDate) { _ in
            if booster.lastBoostDate != nil {
                monitor.refresh()
                showResult = true
            }
        }
        .alert("Boost เสร็จสิ้น", isPresented: $showResult) {
            Button("ตกลง", role: .cancel) { }
        } message: {
            Text(resultMessage)
        }
    }

    // MARK: - Sections

    private var background: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop, Theme.bgBottom], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(Theme.cyan.opacity(0.16))
                .frame(width: 380, height: 380)
                .blur(radius: 90)
                .offset(x: 150, y: -260)
            Circle()
                .fill(Theme.neon.opacity(0.12))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: -150, y: 380)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .foregroundColor(Theme.neon)
                Text("FPS BOOST")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .kerning(1.5)
            }
            Text("\(monitor.deviceModel) · iOS \(monitor.iosVersion) · แบต \(monitor.batteryLevel)%")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.textDim)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    private var fpsCard: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: ringProgress)
                    .stroke(
                        AngularGradient(colors: [Theme.cyan, Theme.neon, Theme.cyan], center: .center),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.35), value: ringProgress)
                VStack(spacing: 2) {
                    Text("\(Int(monitor.fps.rounded()))")
                        .font(.system(size: 58, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .monospacedDigit()
                    Text("FPS")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Theme.textDim)
                        .kerning(2)
                }
            }
            .frame(width: 190, height: 190)
            .padding(.top, 4)

            HStack(spacing: 6) {
                Image(systemName: "display")
                Text("จอเครื่องนี้รองรับสูงสุด \(monitor.maxHz) Hz")
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Theme.textDim)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(cardBackground)
    }

    private var boostButton: some View {
        Button {
            booster.runBoost()
        } label: {
            HStack(spacing: 10) {
                if booster.isBoosting {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .black))
                } else {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 22, weight: .bold))
                }
                Text(booster.isBoosting ? "กำลัง Boost..." : "BOOST NOW")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .kerning(1)
            }
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(
                LinearGradient(colors: [Theme.neon, Theme.cyan], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Theme.neon.opacity(booster.isBoosting ? 0.1 : 0.35), radius: 18, x: 0, y: 8)
            .opacity(booster.isBoosting ? 0.75 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(booster.isBoosting)
    }

    private var scoreCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("คะแนนความพร้อม")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textDim)
                Text("\(score) / 100")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(scoreColor)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("ล้างแคชล่าสุด")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textDim)
                Text(lastFreedText)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(cardBackground)
    }

    private var statGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            StatCard(
                icon: "battery.50",
                tint: monitor.lowPowerMode ? Theme.danger : Theme.neon,
                title: "โหมดประหยัดพลังงาน",
                value: monitor.lowPowerMode ? "เปิดอยู่" : "ปิดอยู่",
                note: monitor.lowPowerMode ? "ควรปิดก่อนเล่นเกม" : "ปิดอยู่ ดีแล้ว"
            )
            StatCard(
                icon: "thermometer.medium",
                tint: monitor.thermalLevel == 0 ? Theme.neon : (monitor.thermalLevel == 1 ? Theme.warn : Theme.danger),
                title: "ความร้อนเครื่อง",
                value: monitor.thermalText,
                note: monitor.thermalLevel == 0 ? "อุณหภูมิปกติ" : "ถ้าร้อนให้พักเครื่อง"
            )
            StatCard(
                icon: "memorychip",
                tint: Theme.cyan,
                title: "RAM ที่แอปนี้ใช้",
                value: String(format: "%.0f MB", monitor.memoryUsedMB),
                note: String(format: "เครื่องมี RAM %.0f GB", monitor.memoryTotalMB / 1024.0)
            )
            StatCard(
                icon: "internaldrive",
                tint: monitor.storageFreeGB < 2 ? Theme.danger : Theme.cyan,
                title: "พื้นที่ว่าง",
                value: String(format: "%.1f GB", monitor.storageFreeGB),
                note: String(format: "จากทั้งหมด %.0f GB", monitor.storageTotalGB)
            )
        }
    }

    private var checksCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "checklist")
                    .foregroundColor(Theme.neon)
                Text("รายการ Boost")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("\(doneCount)/\(myChecks.count)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.textDim)
            }
            ForEach(myChecks) { check in
                CheckRow(check: check) {
                    if let action = check.action {
                        booster.openSetting(action)
                    }
                }
                if check.id != myChecks.last?.id {
                    Divider().background(Color.white.opacity(0.08))
                }
            }
        }
        .padding(20)
        .background(cardBackground)
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "gamecontroller.fill")
                    .foregroundColor(Theme.cyan)
                Text("ปลดล็อกเฟรมในเกม")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            tipRow("1", "เปิดเกม แล้วไปที่ตั้งค่าภาพ เลือกเฟรมเรตสูงสุดที่เกมมี เช่น สูงสุด หรือ 120 FPS")
            tipRow("2", "ตั้งกราฟิกให้สมดุล ถ้าเครื่องร้อนให้ลดความละเอียดเพื่อรักษาเฟรมเรต")
            tipRow("3", "ปิดแอปอื่นและปิดโหมดประหยัดพลังงานก่อนเล่นทุกครั้ง")
            tipRow("4", "ถ้าเกมล็อกไว้ 60 FPS แอปนี้ปลดให้ไม่ได้ เพราะ iOS กันไม่ให้แอปอื่นแก้เกม ต้องใช้ไฟล์มอดหรือ tweak ของเกมนั้นแทน (เสี่ยงแบน)")
        }
        .padding(20)
        .background(cardBackground)
    }

    private var footer: some View {
        Text("FPS Boost · ตัวช่วย Boost สำหรับ iOS · ทำงานในเครื่อง ไม่ส่งข้อมูลออกไป")
            .font(.system(size: 11))
            .foregroundColor(Theme.textDim)
            .multilineTextAlignment(.center)
            .padding(.top, 4)
    }

    // MARK: - Helpers

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(Theme.card.opacity(0.92))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Theme.cardBorder, lineWidth: 1)
            )
    }

    private var ringProgress: CGFloat {
        let maxVal = Double(max(monitor.maxHz, 60))
        return CGFloat(min(max(monitor.fps / maxVal, 0), 1))
    }

    private var score: Int { BoostLogic.readiness(for: monitor) }

    private var scoreColor: Color {
        if score >= 85 { return Theme.neon }
        if score >= 60 { return Theme.warn }
        return Theme.danger
    }

    private var lastFreedText: String {
        if let d = booster.lastBoostDate {
            return String(format: "%.1f MB · %@", booster.freedMB, timeFormatter.string(from: d))
        }
        return "ยังไม่ได้ Boost"
    }

    private var myChecks: [BoostCheck] { BoostLogic.checks(for: monitor) }

    private var doneCount: Int { myChecks.filter { $0.state == .ok }.count }

    private var resultMessage: String {
        var lines: [String] = []
        if booster.freedMB > 0 {
            lines.append(String(format: "ล้างแคชแล้ว %.1f MB", booster.freedMB))
        } else {
            lines.append("ล้างแคชแล้ว (ไม่มีไฟล์ขยะ)")
        }
        lines.append("คะแนนความพร้อม \(score) / 100")
        let remaining = myChecks.filter { $0.state != .ok }.count
        if remaining > 0 {
            lines.append("ยังมีรายการแนะนำอีก \(remaining) ข้อ ดูด้านล่างได้เลย")
        } else {
            lines.append("ทุกอย่างพร้อมแล้ว เปิดเกมได้เลย")
        }
        lines.append("Boost นี้ทำเท่าที่ iOS ให้แอปทำได้: ล้างแคชและเช็กค่าเครื่อง ส่วนการปิดแอปอื่นหรือปลดล็อกเฟรมเกม ต้องทำตามขั้นตอนในรายการ")
        return lines.joined(separator: "\n")
    }

    private func tipRow(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundColor(.black)
                .frame(width: 22, height: 22)
                .background(Theme.cyan)
                .clipShape(Circle())
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct StatCard: View {
    let icon: String
    let tint: Color
    let title: String
    let value: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundColor(tint)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.textDim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Text(note)
                .font(.system(size: 11))
                .foregroundColor(Theme.textDim)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.card.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Theme.cardBorder, lineWidth: 1)
                )
        )
    }
}

struct CheckRow: View {
    let check: BoostCheck
    let onAction: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iconName)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(iconColor)
                .frame(width: 26)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(check.title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                Text(check.detail)
                    .font(.system(size: 13))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if check.state == .manual {
                Text("ทำเอง")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Theme.warn)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.warn.opacity(0.15))
                    .clipShape(Capsule())
            } else if check.state == .warn && check.action != nil {
                Button(action: onAction) {
                    Text("ตั้งค่า")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.warn)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var iconName: String {
        switch check.state {
        case .ok: return "checkmark.circle.fill"
        case .warn: return "exclamationmark.circle.fill"
        case .manual: return "hand.raised.fill"
        }
    }

    private var iconColor: Color {
        switch check.state {
        case .ok: return Theme.neon
        case .warn: return Theme.warn
        case .manual: return Theme.warn
        }
    }
}
