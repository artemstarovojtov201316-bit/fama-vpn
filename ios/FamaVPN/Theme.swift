import SwiftUI

/// Палитра и стили тёмной темы (аналог десктопной Theme).
enum Theme {
    static let bg = Color(red: 0.039, green: 0.055, blue: 0.075)        // #0A0E13
    static let bgSoft = Color(red: 0.063, green: 0.082, blue: 0.110)    // #10151C
    static let card = Color(red: 0.090, green: 0.118, blue: 0.153)      // #171E27
    static let cardActive = Color(red: 0.106, green: 0.180, blue: 0.165)
    static let border = Color(red: 0.157, green: 0.196, blue: 0.247)
    static let text = Color(red: 0.929, green: 0.949, blue: 0.973)
    static let muted = Color(red: 0.533, green: 0.580, blue: 0.643)
    static let accent = Color(red: 0.243, green: 0.839, blue: 0.580)    // #3ED694
    static let accentDark = Color(red: 0.102, green: 0.361, blue: 0.267)
    static let danger = Color(red: 0.925, green: 0.384, blue: 0.349)
    static let warn = Color(red: 0.941, green: 0.698, blue: 0.314)

    static func pingColor(_ ms: Int?) -> Color {
        guard let ms else { return muted }
        if ms < 150 { return accent }
        if ms < 400 { return warn }
        return danger
    }
}

/// Карточка с закруглением и обводкой.
struct CardBackground: ViewModifier {
    var fill: Color = Theme.card
    var border: Color = Theme.border
    var radius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(border, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func cardStyle(fill: Color = Theme.card,
                   border: Color = Theme.border,
                   radius: CGFloat = 16) -> some View {
        modifier(CardBackground(fill: fill, border: border, radius: radius))
    }
}