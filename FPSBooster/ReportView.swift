import SwiftUI

struct ReportView: View {
    @EnvironmentObject var store: ReportStore

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if let latest = store.latest {
                        ReportCard(report: latest, expanded: true)
                        if store.reports.count > 1 {
                            Text("ประวัติรายงาน")
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.top, 4)
                            ForEach(Array(store.reports.dropFirst())) { report in
                                ReportCard(report: report, expanded: false)
                            }
                        }
                        Button {
                            store.clear()
                        } label: {
                            Text("ล้างประวัติรายงาน")
                        }
                        .buttonStyle(GhostButtonStyle(color: Theme.textDim))
                        .padding(.top, 4)
                    } else {
                        emptyCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 120)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Optimization Report")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(.white)
            Text("รายงานจริงจากเครื่อง: ตรวจอะไรแล้ว ปรับอะไรจริง และอะไรต้องทำต่อเอง")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.textDim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var emptyCard: some View {
        GlassCard(padding: 24) {
            VStack(spacing: 10) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(Theme.cyan)
                Text("ยังไม่มีรายงาน")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text("กด OPTIMIZE NOW ที่แท็บ Optimize หรือกด START GAME MODE เพื่อสร้างรายงานจริงจากเครื่อง")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textDim)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct ReportCard: View {
    let report: OptimizationReport
    let expanded: Bool

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM HH:mm"
        return formatter
    }()

    var body: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Theme.violet.opacity(0.16))
                            .frame(width: 38, height: 38)
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.violet)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(report.title)
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(ReportCard.formatter.string(from: report.date))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Theme.textDim)
                    }
                    Spacer(minLength: 4)
                    InfoBadge(
                        text: "\(report.scoreBefore) → \(report.scoreAfter)",
                        color: report.scoreAfter >= report.scoreBefore ? Theme.green : Theme.cyan
                    )
                }

                HStack(spacing: 8) {
                    InfoBadge(text: "ตรวจ \(report.checked.count) รายการ", color: Theme.cyan)
                    InfoBadge(text: "ปรับจริง \(report.changed.count)", color: Theme.green)
                    InfoBadge(text: String(format: "%.2f MB", report.freedMB), color: Theme.violet)
                }

                if expanded {
                    if !report.changed.isEmpty {
                        sectionTitle("ปรับเปลี่ยนจริงแล้ว", color: Theme.green)
                        ForEach(report.changed, id: \.self) { item in
                            bullet(item, color: Theme.green, icon: "checkmark.circle.fill")
                        }
                    }
                    if !report.manual.isEmpty {
                        sectionTitle("ต้องให้ผู้ใช้ดำเนินการเอง", color: Theme.warn)
                        ForEach(report.manual, id: \.self) { item in
                            bullet(item, color: Theme.warn, icon: "hand.raised.fill")
                        }
                    }
                    sectionTitle("รายการที่ตรวจสอบแล้ว", color: Theme.cyan)
                    ForEach(report.checked) { line in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: line.state.icon)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(line.state.color)
                                .frame(width: 18)
                                .padding(.top, 1)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(line.title)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                                Text(line.detail)
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.textDim)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                } else {
                    Text("ตรวจ \(report.checked.count) รายการ · ปรับจริง \(report.changed.count) · ต้องทำเอง \(report.manual.count)")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textDim)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
    }

    private func sectionTitle(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy, design: .rounded))
            .foregroundColor(color)
            .padding(.top, 2)
    }

    private func bullet(_ text: String, color: Color, icon: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(color)
                .frame(width: 16)
                .padding(.top, 1)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(Color.white.opacity(0.86))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
