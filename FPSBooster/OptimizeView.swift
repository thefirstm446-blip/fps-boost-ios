import SwiftUI
import UIKit

enum OptimizePhase {
    case idle
    case scanning
    case ready
    case running
    case done
}

struct OptimizeView: View {
    @EnvironmentObject var monitor: DeviceMonitor
    @EnvironmentObject var store: ReportStore

    @State private var phase: OptimizePhase = .idle
    @State private var scanIndex = 0
    @State private var scanProgress: Double = 0
    @State private var spin = false
    @State private var recommendations: [Recommendation] = []
    @State private var selected: Set<String> = []
    @State private var scoreBefore = 0
    @State private var scoreAfter = 0
    @State private var freedMB: Double = 0
    @State private var changed: [String] = []
    @State private var manualTasks: [String] = []
    @State private var settingsTargets: [SettingTarget] = []

    private let scanSteps = [
        "อ่านสถานะเครื่องและความร้อน",
        "ตรวจแบตเตอรี่และโหมดประหยัดพลังงาน",
        "ตรวจพื้นที่จัดเก็บและแคชแอป",
        "ตรวจการตั้งค่าที่มีผลต่อความลื่นไหล",
        "วัดเวลาเชื่อมต่อเครือข่าย",
        "สรุปคำแนะนำ"
    ]

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    orbSection
                    contentForPhase
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("One-Tap Optimization")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text("ตรวจเครื่อง วิเคราะห์ แล้วเลือกปรับเฉพาะสิ่งที่คุณต้องการ")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.textDim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Orb

    private var orbIcon: String {
        switch phase {
        case .idle: return "wand.and.stars"
        case .scanning: return "magnifyingglass"
        case .ready: return "list.bullet.rectangle"
        case .running: return "gearshape.2.fill"
        case .done: return "checkmark.seal.fill"
        }
    }

    private var orbText: String {
        switch phase {
        case .idle:
            return "พร้อมตรวจสอบ"
        case .scanning:
            let index = min(scanIndex, scanSteps.count - 1)
            return scanSteps.isEmpty ? "กำลังตรวจสอบ" : scanSteps[index]
        case .ready:
            return "พบ \(recommendations.count) รายการ"
        case .running:
            return "กำลังดำเนินการ"
        case .done:
            return "ดำเนินการเสร็จสิ้น"
        }
    }

    private var orbSection: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Theme.cyan.opacity(0.20), Color.clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 130
                        )
                    )
                    .frame(width: 250, height: 250)
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: 10)
                    .frame(width: 190, height: 190)
                Circle()
                    .trim(from: 0, to: CGFloat(max(0.02, min(1, scanProgress))))
                    .stroke(
                        AngularGradient(colors: [Theme.cyan, Theme.neonBlue, Theme.violet, Theme.cyan], center: .center),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 190, height: 190)
                    .shadow(color: Theme.cyan.opacity(0.55), radius: 10)
                if phase == .scanning {
                    Circle()
                        .trim(from: 0, to: 0.26)
                        .stroke(Theme.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 214, height: 214)
                        .rotationEffect(.degrees(spin ? 360 : 0))
                }
                VStack(spacing: 6) {
                    Image(systemName: orbIcon)
                        .font(.system(size: 38, weight: .bold))
                        .foregroundColor(Theme.cyan)
                    Text(orbText)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 36)
                }
            }
            .frame(width: 250, height: 250)
            .onChange(of: phase) { newPhase in
                if newPhase == .scanning {
                    spin = false
                    withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                        spin = true
                    }
                }
            }

            if phase == .idle || phase == .done {
                Button {
                    runScan()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "bolt.fill")
                        Text(phase == .done ? "OPTIMIZE AGAIN" : "OPTIMIZE NOW")
                    }
                }
                .buttonStyle(PrimaryGlowButtonStyle())
            }

            if phase == .scanning {
                Text("กำลังตรวจสอบเครื่อง... \(Int(scanProgress * 100))%")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.cyan)
            }
        }
    }

    // MARK: - Phase content

    @ViewBuilder
    private var contentForPhase: some View {
        switch phase {
        case .idle:
            introCard
        case .scanning:
            scanCard
        case .ready:
            readySection
        case .running:
            runningCard
        case .done:
            resultCard
        }
    }

    private var introCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                introRow("ตรวจสถานะจริงจากเครื่อง: ความร้อน แบตเตอรี่ พื้นที่ เครือข่าย และการตั้งค่า")
                introRow("ให้คุณเลือกเองว่าจะปรับรายการไหนก่อนดำเนินการ")
                introRow("รายงานแยกชัดว่าอะไรทำแล้วจริง และอะไรต้องไปทำต่อใน Settings")
            }
        }
    }

    private func introRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Theme.cyan)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color.white.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var scanCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(0..<scanSteps.count, id: \.self) { index in
                    HStack(spacing: 10) {
                        if index < scanIndex {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(Theme.green)
                        } else if index == scanIndex {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Theme.cyan))
                                .scaleEffect(0.8)
                                .frame(width: 15, height: 15)
                        } else {
                            Image(systemName: "circle")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Theme.textDim.opacity(0.4))
                                .frame(width: 15, height: 15)
                        }
                        Text(scanSteps[index])
                            .font(.system(size: 13, weight: index == scanIndex ? .bold : .regular))
                            .foregroundColor(index <= scanIndex ? .white : Theme.textDim)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    private var readySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            GlassCard(padding: 16) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("พบคำแนะนำ")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Theme.textDim)
                        Text("\(recommendations.count) รายการ · เลือก \(selected.count)")
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    Spacer(minLength: 4)
                    RingGauge(progress: Double(scoreBefore) / 100.0, lineWidth: 8, colors: [Theme.cyan, Theme.neonBlue])
                        .frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("คะแนน")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Theme.textDim)
                        Text("\(scoreBefore)")
                            .font(.system(size: 20, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                    }
                }
            }

            GlassCard(padding: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(OptimizationCategory.allCases) { category in
                        let items = recommendations.filter { $0.category == category }
                        if !items.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: category.icon)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(category.tint)
                                Text(category.title)
                                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.top, 2)
                            ForEach(items) { rec in
                                SelectableRecRow(
                                    rec: rec,
                                    isSelected: selected.contains(rec.id),
                                    selectable: rec.needsAttention,
                                    onToggle: { toggle(rec) },
                                    onAction: { openTarget(rec.settingsTarget) }
                                )
                                if rec.id != items.last?.id {
                                    Divider().background(Theme.hairline)
                                }
                            }
                        }
                    }
                }
            }

            Button {
                applySelected()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bolt.fill")
                    Text(selected.isEmpty ? "APPLY SELECTED" : "APPLY SELECTED (\(selected.count))")
                }
            }
            .buttonStyle(PrimaryGlowButtonStyle())
            .disabled(selected.isEmpty)
            .opacity(selected.isEmpty ? 0.4 : 1)

            Button {
                runScan()
            } label: {
                Text("สแกนใหม่")
            }
            .buttonStyle(GhostButtonStyle(color: Theme.textDim))
        }
    }

    private var runningCard: some View {
        GlassCard(padding: 20) {
            VStack(spacing: 10) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Theme.cyan))
                Text("กำลังดำเนินการกับรายการที่เลือก...")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var resultCard: some View {
        GlassCard(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(Theme.green)
                    Text("สรุปผลการปรับ")
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                HStack(spacing: 10) {
                    ResultStat(title: "คะแนนความพร้อม", value: "\(scoreBefore) → \(scoreAfter)", tint: Theme.cyan)
                    ResultStat(title: "แคชที่ล้างได้", value: String(format: "%.2f MB", freedMB), tint: Theme.green)
                }
                if !changed.isEmpty {
                    Text("ปรับเปลี่ยนจริงแล้ว")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.green)
                        .padding(.top, 2)
                    ForEach(changed, id: \.self) { item in
                        bulletRow(item, color: Theme.green, icon: "checkmark.circle.fill")
                    }
                }
                if !manualTasks.isEmpty {
                    Text("ต้องให้คุณดำเนินการต่อ")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.warn)
                        .padding(.top, 2)
                    ForEach(manualTasks, id: \.self) { item in
                        bulletRow(item, color: Theme.warn, icon: "hand.raised.fill")
                    }
                }
                if !settingsTargets.isEmpty {
                    Text("เปิดหน้าตั้งค่าที่เกี่ยวข้อง")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.textDim)
                        .padding(.top, 2)
                    ForEach(settingsTargets, id: \.self) { target in
                        Button {
                            SystemActions.openSetting(target)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "gearshape.fill")
                                Text("เปิด Settings: \(target.title)")
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Spacer(minLength: 4)
                                Image(systemName: "arrow.up.right")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Theme.cyan)
                            .padding(12)
                            .background(Theme.cyan.opacity(0.10))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func bulletRow(_ text: String, color: Color, icon: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(color)
                .frame(width: 16)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color.white.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Actions

    private func runScan() {
        guard phase != .scanning && phase != .running else { return }
        recommendations = []
        selected = []
        resultReportReset()
        phase = .scanning
        scanIndex = 0
        scanProgress = 0
        monitor.refresh()
        monitor.refreshNotificationStatus()
        monitor.ping()
        Task { @MainActor in
            for index in 0..<scanSteps.count {
                scanIndex = index
                withAnimation(.easeInOut(duration: 0.3)) {
                    scanProgress = Double(index) / Double(scanSteps.count)
                }
                let waitMs: UInt64 = (index == scanSteps.count - 1) ? 1400 : 420
                try? await Task<Never, Never>.sleep(nanoseconds: waitMs * 1_000_000)
            }
            finishScan()
        }
    }

    private func resultReportReset() {
        freedMB = 0
        changed = []
        manualTasks = []
        settingsTargets = []
        scoreAfter = 0
    }

    private func finishScan() {
        monitor.refresh()
        let recs = OptimizationEngine.recommendations(for: monitor)
        recommendations = recs
        scoreBefore = OptimizationEngine.score(for: monitor)
        selected = Set(recs.filter { $0.needsAttention }.map { $0.id })
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            scanProgress = 1
            phase = .ready
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func toggle(_ rec: Recommendation) {
        if selected.contains(rec.id) {
            selected.remove(rec.id)
        } else {
            selected.insert(rec.id)
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func openTarget(_ target: SettingTarget?) {
        if let target = target {
            SystemActions.openSetting(target)
        }
    }

    private func applySelected() {
        guard phase == .ready else { return }
        phase = .running
        let chosen = recommendations.filter { selected.contains($0.id) && !$0.isManual }
        let before = scoreBefore
        Task { @MainActor in
            var changedList: [String] = []
            var manualList: [String] = []
            var targets: [SettingTarget] = []
            var freed: Double = 0

            for rec in chosen {
                switch rec.action {
                case .clearCache:
                    let mb = SystemActions.clearAppCache()
                    freed += mb
                    changedList.append(String(format: "ล้างแคชแอปแล้ว %.2f MB", mb))
                    try? await Task<Never, Never>.sleep(nanoseconds: 250_000_000)
                case .runShortcut(let name):
                    if SystemActions.runShortcut(named: name) {
                        changedList.append("ส่งคำสั่ง Shortcut \"\(name)\" แล้ว")
                    } else {
                        manualList.append("สร้าง Shortcut ชื่อ \"\(name)\" ในแอป Shortcuts")
                    }
                case .openSettings(let target):
                    if !targets.contains(target) {
                        targets.append(target)
                    }
                    manualList.append("ตั้งค่า \(target.title): \(rec.title)")
                case .manual:
                    manualList.append(rec.title)
                }
            }

            monitor.refresh()
            try? await Task<Never, Never>.sleep(nanoseconds: 400_000_000)
            monitor.refresh()

            let after = OptimizationEngine.score(for: monitor)
            let report = OptimizationReport(
                title: "One-Tap Optimization",
                scoreBefore: before,
                scoreAfter: after,
                freedMB: freed,
                checked: OptimizationEngine.lines(from: recommendations),
                changed: changedList,
                manual: manualList
            )
            store.add(report)

            freedMB = freed
            changed = changedList
            manualTasks = manualList
            settingsTargets = targets
            scoreAfter = after
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                phase = .done
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

// MARK: - Components

struct SelectableRecRow: View {
    let rec: Recommendation
    let isSelected: Bool
    let selectable: Bool
    let onToggle: () -> Void
    let onAction: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if selectable {
                Button(action: onToggle) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(isSelected ? Theme.cyan : Theme.textDim)
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: rec.state.icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(rec.state.color)
                    .frame(width: 20)
                    .padding(.top, 1)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(rec.title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    if let target = rec.settingsTarget {
                        Button {
                            onAction()
                            _ = target
                        } label: {
                            Text(rec.actionTitle)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Theme.cyan)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Theme.cyan.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(rec.detail)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
                if rec.needsAttention || rec.state == .manual {
                    InfoBadge(text: rec.state.label, color: rec.state.color)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

struct ResultStat: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(Theme.textDim)
            Text(value)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.navy.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
