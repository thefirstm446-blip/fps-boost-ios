import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

enum Theme {
    static let bgTop = Color(hex: 0x05070F)
    static let bgMid = Color(hex: 0x071226)
    static let bgBottom = Color(hex: 0x02040A)
    static let navy = Color(hex: 0x0B1630)
    static let cardTop = Color(hex: 0x13213F)
    static let cardBottom = Color(hex: 0x081120)
    static let cyan = Color(hex: 0x16E0FF)
    static let neonBlue = Color(hex: 0x2F7BFF)
    static let violet = Color(hex: 0x7C5CFF)
    static let green = Color(hex: 0x35F0A0)
    static let warn = Color(hex: 0xFFB547)
    static let danger = Color(hex: 0xFF4D6D)
    static let textDim = Color.white.opacity(0.58)
    static let hairline = Color.white.opacity(0.08)
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bgTop, Theme.bgMid, Theme.bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Theme.cyan.opacity(0.16), Color.clear], center: .topTrailing, startRadius: 20, endRadius: 420)
            RadialGradient(colors: [Theme.neonBlue.opacity(0.16), Color.clear], center: .bottomLeading, startRadius: 20, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.10), Theme.cardBottom.opacity(0.82)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Theme.cyan.opacity(0.40), Color.white.opacity(0.05), Theme.neonBlue.opacity(0.30)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Theme.cyan.opacity(0.10), radius: 18, x: 0, y: 8)
    }
}

struct StatusPill: View {
    let text: String
    var color: Color = Theme.cyan

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.13))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 1))
    }
}

struct SectionHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Text(subtitle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.textDim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PrimaryGlowButtonStyle: ButtonStyle {
    var color: Color = Theme.cyan

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundColor(Color(hex: 0x031018))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(colors: [color, Theme.neonBlue], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: color.opacity(configuration.isPressed ? 0.25 : 0.55), radius: configuration.isPressed ? 8 : 18, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct GhostButtonStyle: ButtonStyle {
    var color: Color = Theme.cyan

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .heavy, design: .rounded))
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(color.opacity(configuration.isPressed ? 0.20 : 0.10))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(color.opacity(0.55), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct RingGauge: View {
    var progress: Double
    var lineWidth: CGFloat = 12
    var colors: [Color] = [Theme.cyan, Theme.neonBlue]

    private var strokeColors: [Color] {
        let base = colors.isEmpty ? [Theme.cyan] : colors
        return base + [base[0]]
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(max(0.001, min(1, progress))))
                .stroke(
                    AngularGradient(colors: strokeColors, center: .center),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: (colors.first ?? Theme.cyan).opacity(0.55), radius: 8)
        }
    }
}

struct Sparkline: View {
    var values: [Double]
    var color: Color = Theme.cyan

    var body: some View {
        GeometryReader { geo in
            if values.count > 1 {
                let points = self.points(in: geo.size)
                Path { path in
                    path.move(to: points[0])
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                }
                .stroke(
                    LinearGradient(colors: [color.opacity(0.25), color], startPoint: .leading, endPoint: .trailing),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }

    private func points(in size: CGSize) -> [CGPoint] {
        guard values.count > 1 else { return [] }
        let minV = values.min() ?? 0
        let maxV = values.max() ?? 1
        let span = max(maxV - minV, 0.0001)
        let stepX = size.width / CGFloat(values.count - 1)
        var result: [CGPoint] = []
        for (index, value) in values.enumerated() {
            let x = CGFloat(index) * stepX
            let ratio = CGFloat((value - minV) / span)
            let y = size.height - ratio * max(size.height - 6, 1) - 3
            result.append(CGPoint(x: x, y: y))
        }
        return result
    }
}

struct StatTile: View {
    let icon: String
    let tint: Color
    let title: String
    let value: String
    let note: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(tint)
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.textDim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Text(value)
                .font(.system(size: 21, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(note)
                .font(.system(size: 11))
                .foregroundColor(Theme.textDim)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Theme.cardTop.opacity(0.85), Theme.cardBottom.opacity(0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(tint.opacity(0.22), lineWidth: 1)
                )
        )
    }
}

struct InfoBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundColor(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(color.opacity(0.14))
            .clipShape(Capsule())
    }
}
