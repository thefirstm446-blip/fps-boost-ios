import SwiftUI
import UIKit

struct GameSessionView: View {
    @EnvironmentObject var monitor: DeviceMonitor
    @EnvironmentObject var gameMode: GameModeManager
    @EnvironmentObject var store: ReportStore
    @State private var pulse = false

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    if let summary = gameMode.summary, !gameMode.isActive {
                        summaryContent(summary)
                    } else {
                        activeContent
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }

    // MARK: - Active session

    private var activeContent: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("GAME MODE")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .kerning(1.2)
                    Text(gameMode.isActive ? "โหมดเกมกำลังทำงาน" : "กำลังเตรียมเครื่อง...")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(gameMode.isActive ? Theme.green : Theme.textDim)
                }
                Spacer()
                Button {
                    gameMode.dismissSession()
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            orb

            if !gameMode.isActive {
                HStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Theme.cyan))
                    Text("กำลังตรวจสอบและเตรียมเครื่อง...")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.vertical, 4)
            }

            stepsCard

            if gameMode.isActive {
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    gameMode.finish(monitor: monitor, store: store)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "stop.fill")
                        Text("END GAME MODE")
                    }
                }
                .buttonStyle(PrimaryGlowButtonStyle(color: Theme.danger))

                Button {
                    gameMode.dismissSession()
                } label: {
                    Text("ซ่อนหน้าต่าง (Game Mode ยังทำงานอยู่)")
                }
                .buttonStyle(GhostButtonStyle(color: Theme.textDim))
            }
        }
    }

    private var orb: some View {
        ZStack {
            Circle()
                .stroke(Theme.cyan.opacity(0.14), lineWidth: 18)
                .frame(width: 206, height: 206)
                .scaleEffect(pulse ? 1.06 : 0.95)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Theme.cyan.opacity(0.28), Color.clear],
                        center: .center,
                        startRadius: 6,
                        endRadius: 110
                    )
                )
                .frame(width: 224, height: 224)
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 8)
                .frame(width: 176, height: 176)
            VStack(spacing: 4) {
                Image(systemName: gameMode.isActive ? "gamecontroller.fill" : "bolt.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Theme.cyan)
                if gameMode.isActive, let started = gameMode.startedAt {
                    TimelineView(.periodic(from: Date(), by: 1.0)) { context in
                        Text(TimeText.clock(from: started, to: context.date))
                            .font(.system(size: 36, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .monospacedDigit()
                    }
                    Text("เวลาเล่น")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Theme.textDim)
                } else {
                    Text("เตรียมเครื่อง")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
            }
        }
        .frame(width: 230, height: 230)
    }

    private var stepsCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "checklist")
                        .foregroundColor(Theme.cyan)
                    Text("การตรวจสอบและสิ่งที่ทำ")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(gameMode.steps.count)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.textDim)
                }
                if gameMode.steps.isEmpty {
                    Text("กำลังเริ่มตรวจสอบ...")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textDim)
                }
                ForEach(gameMode.steps) { step in
                    GameStepRow(step: step)
                    if step.id != gameMode.steps.last?.id {
                        Divider().background(Theme.hairline)
                    }
                }
            }
        }
    }

    // MARK: - Summary

    private func summaryContent(_ report: OptimizationReport) -> some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Theme.green.opacity(0.14))
                    .frame(width: 92, height: 92)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundColor(Theme.green)
            }
            .padding(.top, 10)
            Text("จบ Game Mode แล้ว")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text(report.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.textDim)

            GlassCard(padding: 16) {
                HStack(spacing: 8) {
                    SummaryStat(title: "คะแนนก่อน", value: "\(report.scoreBefore)", tint: Theme.textDim)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.textDim)
                    SummaryStat(title: "คะแนนหลัง", value: "\(report.scoreAfter)", tint: Theme.green)
                    Divider()
                        .frame(height: 34)
                        .background(Theme.hairline)
                    SummaryStat(title: "แคชที่ล้าง", value: String(format: "%.2f MB", report.freedMB), tint: Theme.cyan)
                }
            }

            sectionCard(title: "คืนค่าและปรับแล้ว", icon: "arrow.uturn.backward.circle.fill", color: Theme.green, items: report.changed)
            sectionCard(title: "ต้องทำต่อเอง", icon: "hand.raised.fill", color: Theme.warn, items: report.manual)

            GlassCard(padding: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "list.bullet.rectangle")
                            .foregroundColor(Theme.cyan)
                        Text("สรุปสิ่งที่ตรวจ")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    ForEach(report.checked) { line in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: line.state.icon)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(line.state.color)
                                .frame(width: 18)
                                .padding(.top, 1)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(line.title)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(.white)
                                Text(line.detail)
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.textDim)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }

            Button {
                gameMode.dismissSession()
            } label: {
                Text("เสร็จสิ้น")
            }
            .buttonStyle(PrimaryGlowButtonStyle())
        }
    }

    private func sectionCard(title: String, icon: String, color: Color, items: [String]) -> some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .foregroundColor(color)
                    Text(title)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
                if items.isEmpty {
                    Text("ไม่มีรายการ")
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textDim)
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
}

struct GameStepRow: View {
    let step: GameStep

    private var settingsTarget: SettingTarget? {
        if let action = step.action, case .openSettings(let target) = action {
            return target
        }
        return nil
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: step.state.icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(step.state.color)
                .frame(width: 22)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(step.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                Text(step.detail)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            if let target = settingsTarget, let title = step.actionTitle {
                Button {
                    SystemActions.openSetting(target)
                } label: {
                    Text(title)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(step.state.color)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct SummaryStat: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(Theme.textDim)
            Text(value)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }
}
