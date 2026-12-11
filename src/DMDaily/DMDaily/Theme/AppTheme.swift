import SwiftUI

enum AppTheme {
    static let accent = Color(hex: "#2563EB")
    static let income = Color(hex: "#10B981")
    static let expense = Color(hex: "#EF4444")
    static let warning = Color(hex: "#F59E0B")
    static let purple = Color(hex: "#8B5CF6")

    static let heroGradient = LinearGradient(
        colors: [
            Color(hex: "#1E3A8A"),
            Color(hex: "#2563EB"),
            Color(hex: "#3B82F6")
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardCornerRadius: CGFloat = 20
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (37, 99, 235)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: 1.0
        )
    }
}

struct CardStyleModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func dmCardStyle() -> some View {
        modifier(CardStyleModifier())
    }
}
