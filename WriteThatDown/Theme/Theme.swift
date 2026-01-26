import SwiftUI

// MARK: - AnuPpuccin / Rosé Pine Light Theme

enum Theme {
    // MARK: - Core Colors (Rosé Pine Light)

    /// Main background - warm cream/beige
    static let base = Color(hex: "EEE6DD")

    /// Slightly darker background for cards/surfaces
    static let mantle = Color(hex: "E6DBD1")

    /// Even darker for borders, dividers
    static let crust = Color(hex: "DDD0C6")

    /// Surface colors for UI elements
    static let surface0 = Color(hex: "DCD3CB")
    static let surface1 = Color(hex: "D1C9C2")
    static let surface2 = Color(hex: "CAC1B9")

    // MARK: - Text Colors

    /// Primary text - muted purple
    static let text = Color(hex: "575279")

    /// Secondary text
    static let subtext1 = Color(hex: "615C84")
    static let subtext0 = Color(hex: "797593")

    /// Overlay/muted text
    static let overlay2 = Color(hex: "807C99")
    static let overlay1 = Color(hex: "9893A5")
    static let overlay0 = Color(hex: "A19CAD")

    // MARK: - Accent Colors

    /// Primary accent - rose/mauve pink (for headers, emphasis)
    static let red = Color(hex: "B4637A")
    static let maroon = Color(hex: "B4637A")

    /// Secondary accent - warm coral/peach
    static let peach = Color(hex: "D6817D")
    static let rosewater = Color(hex: "D6817D")
    static let flamingo = Color(hex: "D6817D")

    /// Tertiary accent - golden yellow
    static let yellow = Color(hex: "EA9D34")

    /// Teal/cyan for links and interactive elements
    static let teal = Color(hex: "56949F")
    static let green = Color(hex: "56949F")

    /// Deep blue for links
    static let blue = Color(hex: "286983")
    static let sky = Color(hex: "286983")
    static let sapphire = Color(hex: "286983")

    /// Lavender/mauve purple
    static let lavender = Color(hex: "907AA9")
    static let mauve = Color(hex: "907AA9")
    static let pink = Color(hex: "907AA9")

    // MARK: - Category Colors (matching AnuPpuccin semantic colors)

    static func categoryColor(for category: WriteThatDown.Category) -> Color {
        switch category {
        case .task: return teal      // Actionable items
        case .idea: return yellow    // Creative/bright
        case .note: return blue      // Informational
        case .question: return lavender // Exploratory
        }
    }

    static func categoryAccent(for category: WriteThatDown.Category) -> Color {
        switch category {
        case .task: return green
        case .idea: return peach
        case .note: return sky
        case .question: return mauve
        }
    }

    // MARK: - Gradients

    static let backgroundGradient = LinearGradient(
        colors: [base, mantle],
        startPoint: .top,
        endPoint: .bottom
    )

    static let cardGradient = LinearGradient(
        colors: [surface0.opacity(0.5), surface1.opacity(0.3)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Shadows

    static let softShadow = Color.black.opacity(0.05)
    static let mediumShadow = Color.black.opacity(0.08)

    // MARK: - Corner Radius

    static let cornerRadiusSmall: CGFloat = 8
    static let cornerRadiusMedium: CGFloat = 12
    static let cornerRadiusLarge: CGFloat = 20
    static let cornerRadiusXL: CGFloat = 28
}

// MARK: - Color Extension for Hex Support

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - View Modifiers

struct ThemedCardModifier: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = Theme.cornerRadiusMedium

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(Theme.surface0.opacity(0.6))
                    .shadow(color: Theme.softShadow, radius: 8, x: 0, y: 2)
            )
    }
}

struct ThemedButtonModifier: ViewModifier {
    var color: Color = Theme.red
    var isProminent: Bool = true

    func body(content: Content) -> some View {
        content
            .font(.headline)
            .fontWeight(.semibold)
            .foregroundStyle(isProminent ? .white : color)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                    .fill(isProminent ? color : color.opacity(0.15))
            )
    }
}

extension View {
    func themedCard(padding: CGFloat = 16, cornerRadius: CGFloat = Theme.cornerRadiusMedium) -> some View {
        modifier(ThemedCardModifier(padding: padding, cornerRadius: cornerRadius))
    }

    func themedButton(color: Color = Theme.red, isProminent: Bool = true) -> some View {
        modifier(ThemedButtonModifier(color: color, isProminent: isProminent))
    }
}

// MARK: - Typography Styles

struct ThemeTypography {
    // Large titles - Rose colored, heavy weight
    static let largeTitle = Font.system(size: 34, weight: .heavy, design: .serif)

    // Section headers - Peach colored
    static let title = Font.system(size: 28, weight: .bold, design: .serif)

    // Subsection headers - Teal colored
    static let title2 = Font.system(size: 22, weight: .semibold, design: .serif)

    // Card titles
    static let headline = Font.system(size: 17, weight: .semibold, design: .serif)

    // Body text
    static let body = Font.system(size: 17, weight: .regular, design: .serif)

    // Secondary text
    static let subheadline = Font.system(size: 15, weight: .regular, design: .serif)

    // Captions
    static let caption = Font.system(size: 12, weight: .medium, design: .serif)

    // Small labels
    static let caption2 = Font.system(size: 11, weight: .regular, design: .serif)
}
