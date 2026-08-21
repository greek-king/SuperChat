import SwiftUI

/// Central "dark terminal / premium hacking" design system.
/// Everything in the UI pulls colors, fonts and effects from here
/// so the whole app stays visually consistent.
enum Theme {
    // MARK: Palette
    static let background      = Color(red: 0.02, green: 0.03, blue: 0.03)
    static let surface         = Color(red: 0.06, green: 0.08, blue: 0.08)
    static let surfaceElevated = Color(red: 0.09, green: 0.12, blue: 0.11)
    static let accent          = Color(red: 0.20, green: 1.00, blue: 0.55) // matrix green
    static let accentDim       = Color(red: 0.10, green: 0.55, blue: 0.35)
    static let danger          = Color(red: 1.00, green: 0.20, blue: 0.25)
    static let textPrimary     = Color(red: 0.85, green: 1.00, blue: 0.90)
    static let textSecondary   = Color(red: 0.45, green: 0.60, blue: 0.55)
    static let border          = Color(red: 0.15, green: 0.30, blue: 0.25)

    // MARK: Fonts (monospaced everywhere = "terminal" feel)
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    // MARK: Reusable modifiers
    struct GlowBorder: ViewModifier {
        var color: Color = Theme.accent
        var radius: CGFloat = 12
        func body(content: Content) -> some View {
            content
                .overlay(
                    RoundedRectangle(cornerRadius: radius)
                        .stroke(color.opacity(0.6), lineWidth: 1)
                )
                .shadow(color: color.opacity(0.35), radius: 8)
        }
    }

    struct CardBackground: ViewModifier {
        func body(content: Content) -> some View {
            content
                .padding()
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .modifier(GlowBorder())
        }
    }
}

extension View {
    func glowBorder(_ color: Color = Theme.accent, radius: CGFloat = 12) -> some View {
        modifier(Theme.GlowBorder(color: color, radius: radius))
    }
    func cardStyle() -> some View {
        modifier(Theme.CardBackground())
    }
}

/// Animated faint "matrix rain" backdrop used behind key screens.
/// Kept cheap (few columns, low frame rate) so it doesn't burn battery.
struct MatrixRainBackground: View {
    let columns: Int = 14
    @State private var offsets: [CGFloat] = []
    let timer = Timer.publish(every: 0.12, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Theme.background.ignoresSafeArea()
                HStack(spacing: geo.size.width / CGFloat(columns)) {
                    ForEach(0..<columns, id: \.self) { i in
                        Text(streamText(seed: i))
                            .font(Theme.mono(12))
                            .foregroundColor(Theme.accent.opacity(0.18))
                            .frame(width: geo.size.width / CGFloat(columns))
                            .offset(y: offsets.indices.contains(i) ? offsets[i] : 0)
                    }
                }
            }
            .onAppear {
                offsets = (0..<columns).map { _ in CGFloat.random(in: -600...0) }
            }
            .onReceive(timer) { _ in
                for i in offsets.indices {
                    offsets[i] += 6
                    if offsets[i] > geo.size.height { offsets[i] = -100 }
                }
            }
        }
        .ignoresSafeArea()
    }

    private func streamText(seed: Int) -> String {
        let chars = "01ABCDEF#$%&アイウエオ"
        var rng = SystemRandomNumberGenerator()
        return String((0..<40).map { _ in chars.randomElement(using: &rng)! }).replacingOccurrences(of: "", with: "\n")
    }
}
