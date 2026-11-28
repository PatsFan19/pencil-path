import SwiftUI
import UIKit

/// Colors and type carried over from the web app: notebook paper, red margin, pencil yellow.
enum Theme {
    static let background = dynamic(0xEEF3F9, 0x18221F)
    static let paper = dynamic(0xFFFFFF, 0x22302B)
    static let ink = dynamic(0x1D2B4F, 0xEEF2EA)
    static let soft = dynamic(0x56627E, 0xA9B8B0)
    static let rule = dynamic(0xC9DAF0, 0x34463F)
    static let margin = dynamic(0xE78C90, 0x9C5558)
    static let pencil = dynamic(0xF4B400, 0xF6C445)
    static let pencilInk = dynamic(0x3A2A00, 0x2A1F00)
    static let chip = dynamic(0xE2EAF5, 0x2C3C36)
    static let good = dynamic(0x227A4A, 0x7FD6A1)
    static let goodBackground = dynamic(0xE3F4EA, 0x1F3A2B)
    static let bad = dynamic(0xB4383D, 0xF2A0A3)
    static let badBackground = dynamic(0xFBE7E7, 0x3D2526)
    static let starOff = dynamic(0xCCD5E3, 0x3E5049)

    /// Rounded system type that follows Dynamic Type.
    /// Andika for reading text (designed for early readers) and Grandstander for heavy headings,
    /// matching the website. Both scale with Dynamic Type. If a bundled font can't load, falls back to
    /// the rounded system font.
    static func font(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        if weight == .heavy || weight == .black {
            return BundledFonts.display(style, name: BundledFonts.displayExtraBold, weight: weight)
        }
        let bold = weight == .bold || weight == .semibold
        guard let name = bold ? BundledFonts.bodyBold : BundledFonts.body else {
            return .system(style, design: .rounded).weight(weight)
        }
        return .custom(name, size: BundledFonts.baseSize(style), relativeTo: style)
    }

    /// The playful display face for big buttons and headings (Grandstander Bold).
    static func display(_ style: Font.TextStyle) -> Font {
        BundledFonts.display(style, name: BundledFonts.displayBold, weight: .bold)
    }

    /// Minimum tap size for kids (Apple's minimum is 44 pt).
    static let tapSize: CGFloat = 52
    /// Readable column width on iPad.
    static let maxContentWidth: CGFloat = 760

    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// Names of the fonts bundled in Resources/Fonts, checked once at launch.
enum BundledFonts {
    static let body = available("Andika")
    static let bodyBold = available("Andika-Bold")
    // Grandstander is one variable font; iOS exposes its weights as named styles.
    static let displayBold = available("GrandstanderRoman-Bold")
    static let displayExtraBold = available("GrandstanderRoman-ExtraBold")

    static var allLoaded: Bool { [body, bodyBold, displayBold, displayExtraBold].allSatisfy { $0 != nil } }

    private static func available(_ name: String) -> String? {
        UIFont(name: name, size: 12) != nil ? name : nil
    }

    static func display(_ style: Font.TextStyle, name: String?, weight: Font.Weight) -> Font {
        guard let name else { return .system(style, design: .rounded).weight(weight) }
        return .custom(name, size: baseSize(style), relativeTo: style)
    }

    /// Apple's default sizes for each text style; Dynamic Type scales from these.
    static func baseSize(_ style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline, .body: return 17
        case .callout: return 16
        case .subheadline: return 15
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        @unknown default: return 17
        }
    }
}

// MARK: - Buttons

/// Big yellow pencil button for the main action on a screen.
struct PencilButtonStyle: ButtonStyle {
    var ghost = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.display(.title3))
            .multilineTextAlignment(.center)
            .foregroundColor(ghost ? Theme.ink : Theme.pencilInk)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(minHeight: Theme.tapSize)
            .background(Capsule().fill(ghost ? Theme.chip : Theme.pencil))
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .contentShape(Capsule())
    }
}

/// Small rounded pill, used for "Read to me" and "Show an example".
struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(Theme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(Capsule().fill(Theme.chip))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule())
    }
}

/// A tappable answer card: multiple-choice options, order items, choose options.
struct OptionButtonStyle: ButtonStyle {
    enum Mark { case none, selected, right, wrong }
    var mark: Mark = .none

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(.title3))
            .foregroundColor(mark == .selected ? Theme.pencilInk : Theme.ink)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: Theme.tapSize, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 14).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(border, lineWidth: 2))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 14))
    }

    private var fill: Color {
        switch mark {
        case .none: return Theme.chip
        case .selected: return Theme.pencil
        case .right: return Theme.goodBackground
        case .wrong: return Theme.badBackground
        }
    }

    private var border: Color {
        switch mark {
        case .right: return Theme.good
        case .wrong: return Theme.bad
        default: return .clear
        }
    }
}

// MARK: - Small pieces

struct StarRow: View {
    let filled: Int
    var max = 3
    var size: CGFloat = 20
    /// Grows the stars with the reader's text size.
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let size = self.size * scale
        HStack(spacing: 2) {
            ForEach(0..<max, id: \.self) { i in
                Image(systemName: "star.fill")
                    .resizable()
                    .frame(width: size, height: size)
                    .foregroundColor(i < filled ? Theme.pencil : Theme.starOff)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(filled) of \(max) stars")
    }
}

/// Uppercase small label, like "Question 2 of 6".
struct Eyebrow: View {
    let text: String
    var color: Color = Theme.soft
    init(_ text: String, color: Color = Theme.soft) { self.text = text; self.color = color }
    var body: some View {
        Text(text.uppercased())
            .font(Theme.font(.footnote, weight: .bold))
            .tracking(0.6)
            .foregroundColor(color)
    }
}

extension View {
    /// Keeps content readable on wide iPads, centered.
    func readableWidth() -> some View {
        frame(maxWidth: Theme.maxContentWidth).frame(maxWidth: .infinity)
    }
}
