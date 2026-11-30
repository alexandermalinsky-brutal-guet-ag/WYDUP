import SwiftUI
import CoreText

// MARK: - Colours
// Flat, bold, Swiss-style. Brand red stays the hero colour; every interest gets its own flat colour.

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }

    static let brandRed  = Color(hex: 0x9B2420)
    /// Light "paper" colour, used for text on dark or red surfaces and for raised panels.
    static let cream     = Color(hex: 0xFAF8F4)
    /// Warm greige screen background.
    static let canvas    = Color(hex: 0xE7E2D8)
    static let ink       = Color(hex: 0x141110)
    static let softText  = Color(hex: 0x6E6862)
    /// Raised panels and unselected chips.
    static let card      = Color(hex: 0xF5F2EC)
    static let pink      = Color(hex: 0xF2A0BF)
    static let line      = Color(hex: 0xD8D1C4)

    // Category palette
    static let tomato    = Color(hex: 0xE8492B)
    static let lemon     = Color(hex: 0xEEDC6A)
    static let sage      = Color(hex: 0x9DBFB7)
    static let tan       = Color(hex: 0xC4A27C)
    static let moss      = Color(hex: 0x7E9C6B)
    static let tangerine = Color(hex: 0xF07A2A)
    static let lilac     = Color(hex: 0xB9B1E6)
    static let sky       = Color(hex: 0x8FB0C9)
    static let stone     = Color(hex: 0xB4ADA3)
}

extension Interest {
    /// Each interest has its own flat block colour.
    var color: Color {
        switch self {
        case .sports: .tomato
        case .music: .lemon
        case .games: .sage
        case .art: .pink
        case .photography: .tan
        case .skating: .moss
        case .food: .tangerine
        case .study: .lilac
        case .outdoors: .sky
        case .film: .stone
        }
    }
}

// MARK: - Type
// Big, tight, grotesk headlines (SF Pro) with huge numbers, like Swiss posters.

enum Fonts {
    static func registerBundled() {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [])
                 + (Bundle.main.urls(forResourcesWithExtension: "otf", subdirectory: nil) ?? [])
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func heading(_ size: CGFloat, italic: Bool = false) -> Font {
        .system(size: size, weight: size >= 40 ? .semibold : .bold).leading(.tight)
    }

    static func number(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium).monospacedDigit()
    }

    static func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

extension View {
    /// A headline: bold grotesk with tight letter spacing.
    func display(_ size: CGFloat) -> some View {
        font(Fonts.heading(size)).tracking(-size * 0.035)
    }

    /// Condensed, heavy, all-caps poster type, like "DYNAMIC HEROIC STRETCH".
    func poster(_ size: CGFloat) -> some View {
        font(.system(size: size, weight: .black).width(.compressed).leading(.tight))
            .textCase(.uppercase)
    }

    /// A big number, like "14" or "67" in the references.
    func bigNumber(_ size: CGFloat) -> some View {
        font(Fonts.number(size)).tracking(-size * 0.05)
    }
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.text(17, .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .foregroundStyle(filled ? Color.cream : Color.ink)
            .background(filled ? Color.ink : Color.clear, in: Capsule())
            .overlay(Capsule().stroke(Color.ink, lineWidth: filled ? 0 : 1.5))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// The big round button from the references ("More").
struct RoundButtonStyle: ButtonStyle {
    var color: Color = .brandRed
    var size: CGFloat = 96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Fonts.text(16, .semibold))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.cream)
            .frame(width: size, height: size)
            .background(color, in: Circle())
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.4), value: configuration.isPressed)
    }
}

// MARK: - Small pieces

struct Chip: View {
    let label: String
    var emoji: String? = nil
    var selected = false
    var compact = false

    var body: some View {
        HStack(spacing: 6) {
            if let emoji { Text(emoji) }
            Text(label)
        }
        .font(Fonts.text(compact ? 13 : 15, .semibold))
        .padding(.horizontal, compact ? 12 : 16)
        .padding(.vertical, compact ? 7 : 11)
        .foregroundStyle(selected ? Color.cream : Color.ink)
        .background(selected ? Color.ink : Color.card, in: Capsule())
    }
}

struct VerifiedBadge: View {
    var compact = false
    var body: some View {
        Group {
            if compact {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.ink)
            } else {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                    Text("Verified student")
                }
                .font(Fonts.text(12, .semibold))
                .foregroundStyle(Color.cream)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.ink, in: Capsule())
            }
        }
        .accessibilityLabel(Text("Verified student"))
    }
}

/// A friendly geometric character with eyes. No photos of real teens, ever.
struct Avatar: View {
    let person: Person
    var size: CGFloat = 48

    private var variant: Int {
        person.id.unicodeScalars.reduce(0) { $0 + Int($1.value) } % 4
    }

    var body: some View {
        ZStack {
            Circle().fill(Color.card)
            switch variant {
            case 0: // dome rising from the bottom
                Circle().fill(person.color)
                    .frame(width: size * 1.0, height: size * 1.0)
                    .offset(y: size * 0.32)
                eyes.offset(y: size * 0.02)
            case 1: // round face
                Circle().fill(person.color)
                    .frame(width: size * 0.8, height: size * 0.8)
                eyes
            case 2: // tall pill
                Capsule().fill(person.color)
                    .frame(width: size * 0.6, height: size * 1.1)
                    .offset(y: size * 0.24)
                eyes.offset(y: -size * 0.02)
            default: // soft block
                RoundedRectangle(cornerRadius: size * 0.22)
                    .fill(person.color)
                    .frame(width: size * 0.82, height: size * 0.82)
                    .offset(y: size * 0.2)
                eyes.offset(y: size * 0.06)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.canvas, lineWidth: size > 40 ? 3 : 2))
        .accessibilityLabel(Text(person.name))
    }

    private var eyes: some View {
        HStack(spacing: size * 0.1) {
            eye
            eye
        }
    }

    private var eye: some View {
        ZStack {
            Circle().fill(Color.cream).frame(width: size * 0.18, height: size * 0.18)
            Circle().fill(Color.ink).frame(width: size * 0.1, height: size * 0.1)
                .offset(x: size * 0.015, y: size * 0.01)
        }
    }
}

struct SectionTitle: View {
    let text: LocalizedStringKey
    var body: some View {
        Text(text)
            .display(22)
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A small grey label, like "Maintenance" or "Accessories" in the references.
struct Eyebrow: View {
    let text: LocalizedStringKey
    var body: some View {
        Text(text)
            .font(Fonts.text(13, .medium))
            .foregroundStyle(Color.softText)
    }
}

/// Flat brand-red block with big overlapping circles. Replaces the old dotted pattern.
struct DottedRed: View {
    var color: Color = .brandRed
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                color
                Circle().fill(Color.ink.opacity(0.85))
                    .frame(width: w * 0.75, height: w * 0.75)
                    .position(x: w * 0.78, y: h * 0.22)
                Circle().fill(color)
                    .frame(width: w * 0.22, height: w * 0.22)
                    .position(x: w * 0.62, y: h * 0.38)
                Circle().fill(Color.cream.opacity(0.18))
                    .frame(width: w * 0.55, height: w * 0.55)
                    .position(x: w * 0.08, y: h * 0.95)
            }
        }
        .ignoresSafeArea()
    }
}

/// Lays chips out in rows that wrap.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let s = view.sizeThatFits(.unspecified)
            if x + s.width > maxWidth, x > 0 {
                x = 0; y += rowHeight + spacing; rowHeight = 0
            }
            x += s.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, s.height)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let s = view.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX; y += rowHeight + spacing; rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
        }
    }
}

extension Image {
    /// The WYDUP logo (cream on transparent). Works from the asset catalog or a loose Logo.png.
    static var brandLogo: Image {
        if let ui = UIImage(named: "Logo") { return Image(uiImage: ui) }
        return Image(systemName: "mappin.and.ellipse")
    }
}

/// A multi-line poster headline with tightly stacked lines.
struct Headline: View {
    let lines: [LocalizedStringKey]
    var size: CGFloat = 52

    var body: some View {
        VStack(alignment: .leading, spacing: -size * 0.16) {
            ForEach(lines.indices, id: \.self) { i in
                Text(lines[i]).poster(size)
            }
        }
    }
}
