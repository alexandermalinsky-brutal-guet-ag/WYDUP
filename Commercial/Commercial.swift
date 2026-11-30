// WYDUP – 30 s commercial, 16:9, 1920×1080 @ 30 fps.
// Every frame is a pure function of time t, rendered with SwiftUI's ImageRenderer
// and written to H.264 with AVAssetWriter. Mascots are the same drawings as the app.

import SwiftUI
import AVFoundation
import ImageIO

// MARK: - Palette (same as the app)

extension Color {
    init(hex: UInt32, _ a: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: a)
    }
    static let ink = Color(hex: 0x141110)
    static let cream = Color(hex: 0xFAF8F4)
    static let canvas = Color(hex: 0xE7E2D8)
    static let card = Color(hex: 0xF5F2EC)
    static let brandRed = Color(hex: 0x9B2420)
    static let tomato = Color(hex: 0xE8492B)
    static let lemon = Color(hex: 0xEEDC6A)
    static let sage = Color(hex: 0x9DBFB7)
    static let pink = Color(hex: 0xF2A0BF)
    static let tan = Color(hex: 0xC4A27C)
    static let tangerine = Color(hex: 0xF07A2A)
    static let lake = Color(hex: 0xBFE3F2)
    static let meadow = Color(hex: 0xE9E2CF)
    static let softText = Color(hex: 0x6E6862)
}

let W: CGFloat = 1920, H: CGFloat = 1080, FPS = 30, DURATION = 30.0

// MARK: - Easing

func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
func prog(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp((t - a) / (b - a)) }
func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
func easeIn(_ x: Double) -> Double { x * x * x }
func easeInOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
func backOut(_ x: Double) -> Double {
    let c1 = 1.70158, c3 = c1 + 1
    return 1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2)
}
func bounceOut(_ x: Double) -> Double {
    let n = 7.5625, d = 2.75
    if x < 1 / d { return n * x * x }
    if x < 2 / d { let y = x - 1.5 / d; return n * y * y + 0.75 }
    if x < 2.5 / d { let y = x - 2.25 / d; return n * y * y + 0.9375 }
    let y = x - 2.625 / d; return n * y * y + 0.984375
}
/// 0 → 1 with a springy overshoot, starting at `at`.
func pop(_ t: Double, _ at: Double, _ dur: Double = 0.4) -> Double { backOut(prog(t, at, at + dur)) }

// MARK: - Building blocks

struct Poster: View {
    let text: String
    let size: CGFloat
    var color: Color = .ink
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .black).width(.compressed))
            .foregroundStyle(color)
            .fixedSize()
    }
}

func label(_ s: String, _ size: CGFloat, _ weight: Font.Weight = .semibold, _ color: Color = .ink) -> some View {
    Text(s).font(.system(size: size, weight: weight)).foregroundStyle(color).fixedSize()
}

func buddy(_ shape: MascotShape, _ color: Color, _ pose: MascotPose = .cheer,
           headband: Bool = false, happy: Bool = true) -> Mascot {
    Mascot(shape: shape, color: color, pose: pose, headband: headband, happyEyes: happy,
           animated: false, showGround: false)
}

extension View {
    /// Places the view's top-leading corner at (x, y).
    func topLeft(_ x: CGFloat, _ y: CGFloat) -> some View {
        fixedSize().frame(width: 0, height: 0, alignment: .topLeading).position(x: x, y: y)
    }
    /// Fades in and slides up by `dy` as p goes 0 → 1.
    func reveal(_ p: Double, dy: CGFloat = 40) -> some View {
        opacity(p).offset(y: dy * (1 - p))
    }
}

struct Bubble: View {
    let text: String
    var fill: Color = .cream
    var fg: Color = .ink
    var size: CGFloat = 40
    var width: CGFloat? = nil
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(fg)
            .multilineTextAlignment(.leading)
            .frame(width: width, alignment: .leading)
            .fixedSize(horizontal: width == nil, vertical: true)
            .padding(.horizontal, 30).padding(.vertical, 20)
            .background(fill, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 36, style: .continuous).stroke(Color.ink, lineWidth: 4))
    }
}

/// Grey rain cloud with drops, for sad moments.
struct RainCloud: View {
    let t: Double
    var body: some View {
        ZStack {
            ForEach(0..<6) { i in
                let y = (t * 260 + Double(i) * 37).truncatingRemainder(dividingBy: 110)
                Capsule().fill(Color(hex: 0x7FA7C4))
                    .frame(width: 7, height: 26)
                    .offset(x: CGFloat(i - 3) * 30 + 15, y: 60 + CGFloat(y))
                    .opacity(1 - y / 110)
            }
            Group {
                Circle().frame(width: 120).offset(x: -70, y: 10)
                Circle().frame(width: 160).offset(x: 10, y: -20)
                Circle().frame(width: 110).offset(x: 85, y: 12)
                Capsule().frame(width: 260, height: 80).offset(y: 35)
            }
            .foregroundStyle(Color(hex: 0x9AA0A6))
        }
        .frame(width: 320, height: 220)
    }
}

/// Expanding circle wipe in `color`, centred at `at`.
struct Wipe: View {
    let p: Double
    let color: Color
    let at: CGPoint
    var body: some View {
        Circle().fill(color)
            .frame(width: 4800 * easeIn(p), height: 4800 * easeIn(p))
            .position(at)
    }
}

// MARK: - Scene 1 · Saturday, alone → worries → notification (0–6.8 s)

struct SceneIntro: View {
    let t: Double
    private let mx: CGFloat = 1300, size: CGFloat = 420, my: CGFloat = 640

    var body: some View {
        // Red sinks into the sofa while worrying, then pops back up when the notification lands.
        let shrink = 1 - 0.28 * easeInOut(prog(t, 2.7, 4.8)) + 0.28 * backOut(prog(t, 5.5, 5.95))
        let happy = t >= 5.5
        let hop = sin(.pi * prog(t, 5.6, 5.95)) * 50
        let phoneY = 720 + 60 * (1 - min(1, shrink)) - hop
        // Camera: slow push-in, then a fast zoom into the phone screen.
        let camera = 1 + 0.06 * easeInOut(prog(t, 0, 5.4)) + 48 * easeIn(prog(t, 6.15, 6.8))
        let centre = easeInOut(prog(t, 6.0, 6.5))   // bring the phone to the middle before zooming in
        let gloom = 0.12 * prog(t, 2.7, 4.8) * (1 - prog(t, 5.4, 5.8))

        ZStack {
            Color.canvas
            RoundedRectangle(cornerRadius: 60).fill(Color(hex: 0xC9A983))
                .frame(width: 760, height: 330).position(x: mx, y: 680)
            buddy(.blob, .brandRed, happy ? .cheer : .chill, headband: true, happy: happy)
                .frame(width: size, height: size)
                .rotationEffect(.degrees(happy ? 0 : sin(t * 2.2) * 2), anchor: .bottom)
                .scaleEffect(shrink, anchor: .bottom)
                .offset(y: -hop)
                .position(x: mx, y: my)
            phone.position(x: mx + 70, y: phoneY)
            RoundedRectangle(cornerRadius: 46).fill(Color(hex: 0xB08D66))
                .frame(width: 860, height: 150).position(x: mx, y: 860)
            ForEach([-1.0, 1.0], id: \.self) { s in
                RoundedRectangle(cornerRadius: 40).fill(Color(hex: 0xA07E58))
                    .frame(width: 110, height: 250).position(x: mx + CGFloat(s) * 420, y: 800)
            }
            Rectangle().fill(Color.ink).frame(width: W, height: 5).position(x: W / 2, y: 937)

            RainCloud(t: t)
                .scaleEffect(pop(t, 1.2, 0.4) * (0.85 + 0.15 * prog(t, 2.7, 4.8)))
                .compositingGroup()
                .opacity(1 - prog(t, 5.5, 5.9))
                .offset(y: -90 * easeIn(prog(t, 5.5, 5.9)))
                .position(x: mx, y: 340 + 120 * (1 - min(1, shrink)))

            Text("sigh…").font(.system(size: 40, weight: .semibold).italic()).foregroundStyle(Color.softText)
                .opacity(prog(t, 1.7, 1.9) * (1 - prog(t, 2.3, 2.6)))
                .offset(y: -50 * prog(t, 1.7, 2.6))
                .position(x: mx - 250, y: 520)

            Color.ink.opacity(gloom)

            // "SATURDAY. 15:00. NO PLANS." slams in
            let out = prog(t, 2.45, 2.75)
            VStack(alignment: .leading, spacing: -34) {
                slam("SATURDAY.", at: 0.1)
                slam(t < 1.0 ? "14:59" : "15:00", at: 0.35, color: .brandRed)
                    .scaleEffect(1 + 0.12 * sin(.pi * prog(t, 1.0, 1.25)), anchor: .leading)
                slam("NO PLANS.", at: 0.7)
                    .rotationEffect(.degrees(t > 0.7 && t < 1.0 ? sin(t * 60) * 1.5 : 0))
            }
            .opacity(1 - out)
            .offset(x: -220 * easeIn(out))
            .topLeft(140, 210)

            // Worries
            worry("What if they judge me?", at: 2.75, x: 930, y: 330)
            worry("Who'll even\nbe there?", at: 3.05, x: 1680, y: 320)
            worry("I'll just stay\nhome…", at: 3.35, x: 1690, y: 590)

            // The stat counts up
            let n = Int((87 * easeOut(prog(t, 3.5, 4.4))).rounded())
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .lastTextBaseline, spacing: 0) {
                    Text("\(n)").font(.system(size: 260, weight: .medium)).monospacedDigit()
                        .foregroundStyle(Color.ink)
                    Text("%").font(.system(size: 160, weight: .medium)).foregroundStyle(Color.brandRed)
                }
                label("fear of being judged\nholds teens back.", 58, .bold)
                label("Average agreement · WYDUP survey", 26, .medium, .softText)
                    .padding(.top, 12)
            }
            .reveal(easeOut(prog(t, 3.4, 3.8)))
            .opacity(1 - prog(t, 5.1, 5.35))
            .topLeft(140, 220)

            notification
        }
        .frame(width: W, height: H)
        .scaleEffect(camera, anchor: UnitPoint(x: (mx + 70) / W, y: 720 / H))
        .offset(x: (W / 2 - (mx + 70)) * CGFloat(centre), y: (H / 2 - 720) * CGFloat(centre))
        .background(Color.canvas)
    }

    private func slam(_ text: String, at: Double, color: Color = .ink) -> some View {
        let p = prog(t, at, at + 0.22)
        return Poster(text: text, size: 170, color: color)
            .scaleEffect(1.5 - 0.5 * easeOut(p), anchor: .leading)
            .opacity(p)
    }

    private func worry(_ text: String, at: Double, x: CGFloat, y: CGFloat) -> some View {
        let p = pop(t, at, 0.35) * (1 - easeIn(prog(t, 5.35, 5.6)))
        return Bubble(text: text, size: 44)
            .scaleEffect(p)
            .rotationEffect(.degrees(sin((t - at) * 9) * 2.5))
            .opacity(min(1, p * 2))
            .position(x: x, y: y)
    }

    /// Red's phone: he scrolls, it buzzes, he taps, the screen turns WYDUP red.
    private var phone: some View {
        let buzz = t > 5.15 && t < 5.6 ? sin(t * 90) * 8 : 0
        let open = t >= 5.98
        return ZStack {
            RoundedRectangle(cornerRadius: 14).fill(Color.ink).frame(width: 74, height: 120)
            ZStack {
                open ? Color.brandRed : Color.lake
                if !open {
                    ForEach(0..<4) { i in
                        let y = (t * 70 + Double(i) * 28).truncatingRemainder(dividingBy: 112)
                        Capsule().fill(Color.cream).frame(width: 38, height: 6).offset(y: 52 - CGFloat(y))
                    }
                }
            }
            .frame(width: 60, height: 106)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            // Buzz marks
            if buzz != 0 {
                ForEach([-1.0, 1.0], id: \.self) { s in
                    Capsule().fill(Color.ink).frame(width: 5, height: 30).offset(x: CGFloat(s) * 58)
                }
            }
        }
        .rotationEffect(.degrees(-8 + buzz))
    }

    /// The WYDUP push notification that changes his Saturday.
    private var notification: some View {
        let drop = backOut(prog(t, 5.25, 5.65))
        let press = prog(t, 5.88, 6.08)
        let tap = prog(t, 5.92, 6.3)
        return HStack(spacing: 24) {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.brandRed)
                buddy(.blob, .cream, .cheer, headband: true).padding(10)
            }
            .frame(width: 100, height: 100)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    label("WYDUP", 24, .bold, .softText)
                    Spacer()
                    label("now", 22, .medium, .softText)
                }
                label("Open Sport Vevey · tomorrow 18:30", 38, .bold)
                label("4 people who like sports are going 👀", 30, .medium)
            }
        }
        .padding(26)
        .frame(width: 1000)
        .background(Color.cream, in: RoundedRectangle(cornerRadius: 42, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 42, style: .continuous).stroke(Color.ink, lineWidth: 4))
        .overlay {
            Circle().stroke(Color.brandRed, lineWidth: 6)
                .frame(width: 40 + 200 * tap, height: 40 + 200 * tap)
                .opacity(tap > 0 && tap < 1 ? 1 - tap : 0)
                .offset(x: 260)
        }
        .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
        .scaleEffect(press > 0 && press < 1 ? 1 - 0.05 * sin(.pi * press) : 1)
        .offset(y: -320 * (1 - drop))
        .opacity(t < 5.25 ? 0 : 1)
        .position(x: 960, y: 150)
    }
}

// MARK: - Scene 3 · The app (9–13 s)

struct ScenePhone: View {
    let t: Double
    var body: some View {
        let slide = easeOut(prog(t, 9.0, 9.6))
        ZStack {
            Color.brandRed
            VStack(alignment: .leading, spacing: -44) {
                Poster(text: "WHAT", size: 220, color: .cream).reveal(easeOut(prog(t, 9.2, 9.6)))
                Poster(text: "YOU", size: 220, color: .cream).reveal(easeOut(prog(t, 9.35, 9.75)))
                Poster(text: "DOING?", size: 220, color: .cream).reveal(easeOut(prog(t, 9.5, 9.9)))
            }
            .topLeft(150, 170)
            label("Real events, right around you.", 46, .semibold, .cream)
                .reveal(easeOut(prog(t, 10.5, 11.0)))
                .topLeft(156, 880)

            phone
                .offset(y: 900 * (1 - slide))
                .position(x: 1380, y: 545)
        }
        .frame(width: W, height: H)
    }

    private var phone: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 78, style: .continuous).fill(Color.ink)
            screen
                .frame(width: 450, height: 950)
                .clipShape(RoundedRectangle(cornerRadius: 62, style: .continuous))
            Capsule().fill(Color.ink).frame(width: 130, height: 36).offset(y: -440)
        }
        .frame(width: 490, height: 990)
        .rotationEffect(.degrees(-3 + 3 * easeOut(prog(t, 9.0, 9.8))))
    }

    private var screen: some View {
        ZStack {
            Color.meadow
            // Lake and shoreline
            Circle().fill(Color.lake).frame(width: 900).position(x: 40, y: 1060)
            Path { p in
                p.move(to: CGPoint(x: 0, y: 330)); p.addCurve(to: CGPoint(x: 450, y: 560),
                    control1: CGPoint(x: 150, y: 300), control2: CGPoint(x: 330, y: 460))
            }.stroke(Color.cream, lineWidth: 10)
            Path { p in
                p.move(to: CGPoint(x: 240, y: 0)); p.addLine(to: CGPoint(x: 300, y: 950))
            }.stroke(Color.cream, lineWidth: 8)

            // Header
            VStack(alignment: .leading, spacing: 2) {
                label("Hey Lina", 18, .medium, .softText)
                Poster(text: "WHAT YOU DOING?", size: 40)
            }
            .padding(.horizontal, 22).padding(.vertical, 14)
            .frame(width: 400, alignment: .leading)
            .background(Color.canvas, in: RoundedRectangle(cornerRadius: 28))
            .position(x: 225, y: 130)

            sticker("6", live: 1, at: 9.9, x: 150, y: 400)
            sticker("9", live: 4, at: 10.3, x: 300, y: 580)

            // Picked for you card
            let c = easeOut(prog(t, 11.0, 11.5))
            let tap = prog(t, 12.2, 12.6)
            HStack(spacing: 14) {
                buddy(.blob, .tomato, headband: true)
                    .padding(6)
                    .frame(width: 84, height: 84)
                    .background(Color.cream, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    label("Top pick", 15, .bold, .cream)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.ink, in: Capsule())
                    Poster(text: "OPEN SPORT VEVEY", size: 38)
                    label("Tomorrow · 18:30 · Vevey", 18, .semibold)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(width: 420)
            .background(Color.tomato, in: RoundedRectangle(cornerRadius: 30))
            .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.ink, lineWidth: 3))
            .scaleEffect(tap > 0 && tap < 1 ? 1 - 0.05 * sin(.pi * tap) : 1)
            .overlay {
                Circle().stroke(Color.cream, lineWidth: 6)
                    .frame(width: 40 + 160 * tap, height: 40 + 160 * tap)
                    .opacity(tap > 0 ? 1 - tap : 0)
            }
            .offset(y: 400 * (1 - c))
            .position(x: 225, y: 820)
        }
    }

    private func sticker(_ n: String, live: Int, at: Double, x: CGFloat, y: CGFloat) -> some View {
        let p = pop(t, at)
        let ring = ((t - at) / 1.4).truncatingRemainder(dividingBy: 1)
        return ZStack(alignment: .bottom) {
            Circle().stroke(Color.brandRed, lineWidth: 4)
                .frame(width: 60 + 180 * ring, height: 60 + 180 * ring)
                .opacity(t > at ? (1 - ring) * 0.8 : 0)
                .offset(y: 30 + 90 * ring)
            VStack(spacing: -1) {
                HStack(spacing: 6) {
                    Circle().fill(Color.tomato).frame(width: 30)
                    Circle().fill(Color.lemon).frame(width: 30).offset(x: -16)
                    VStack(alignment: .leading, spacing: -6) {
                        Poster(text: n, size: 40)
                        HStack(spacing: 3) {
                            Circle().fill(Color.brandRed).frame(width: 8)
                            label("\(live) live", 13, .heavy, .brandRed)
                        }
                    }
                    .offset(x: -10)
                }
                .padding(.leading, 8).padding(.trailing, 6).padding(.vertical, 6)
                .background(Color.cream, in: Capsule())
                .overlay(Capsule().stroke(Color.ink, lineWidth: 3))
                Triangle().fill(Color.ink).frame(width: 18, height: 12)
            }
        }
        .scaleEffect(p, anchor: .bottom)
        .position(x: x, y: y)
    }
}

struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.midX, y: r.maxY)); p.closeSubpath()
        }
    }
}

// MARK: - Scene 4 · Who's going + I'm in (13–18 s)

struct SceneGoing: View {
    let t: Double
    private let ground: CGFloat = 860

    var body: some View {
        ZStack {
            Color.canvas
            Poster(text: "WHO'S GOING?", size: 140)
                .reveal(easeOut(prog(t, 13.1, 13.5)))
                .topLeft(140, 90)
            Rectangle().fill(Color.ink).frame(width: 1680, height: 5).position(x: W / 2, y: ground)

            friend(.star, .lemon, "You both like sports", x: 980, land: 13.5)
            friend(.flower, .pink, "You both like music", x: 1290, land: 13.9, happy: false)
            friend(.block, .sage, "You both like games", x: 1600, land: 14.3)

            hero

            button

            label("See who's going before you go.", 44, .semibold)
                .reveal(easeOut(prog(t, 14.8, 15.3)))
                .position(x: W / 2, y: 1000)
        }
        .frame(width: W, height: H)
    }

    private func center(_ size: CGFloat) -> CGFloat { ground - 0.93 * size + size / 2 }

    private func friend(_ shape: MascotShape, _ color: Color, _ tag: String,
                        x: CGFloat, land: Double, happy: Bool = true) -> some View {
        let size: CGFloat = 300
        let drop = bounceOut(prog(t, land - 0.5, land))
        let waving = t > land + 0.2 && Int((t - land) / 0.3) % 2 == 0
        return ZStack {
            buddy(shape, color, t > land + 0.2 ? (waving ? .wave : .cheer) : .cheer, happy: happy)
                .frame(width: size, height: size)
                .offset(y: -900 * (1 - drop))
                .position(x: x, y: center(size))
            label(tag, 24, .bold)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(color, in: Capsule())
                .overlay(Capsule().stroke(Color.ink, lineWidth: 2.5))
                .scaleEffect(pop(t, land + 0.15, 0.35))
                .position(x: x, y: ground + 52)
        }
    }

    private var hero: some View {
        let size: CGFloat = 380
        let happy = t >= 15.4
        let grow = happy ? 0.8 + 0.2 * backOut(prog(t, 15.4, 15.8)) : 0.8
        let jump = sin(.pi * prog(t, 16.75, 17.2)) * 70
        return ZStack {
            buddy(.blob, .brandRed, happy ? .cheer : .chill, headband: true, happy: happy)
                .frame(width: size, height: size)
                .scaleEffect(grow, anchor: .bottom)
                .offset(y: -jump)
                .position(x: 470, y: center(size))
            RainCloud(t: t)
                .scaleEffect(0.7)
                .compositingGroup()
                .opacity(1 - prog(t, 14.8, 15.4))
                .offset(y: -40 * prog(t, 14.8, 15.4))
                .position(x: 470, y: 470)
            // Sparkles when he cheers up
            ForEach(0..<5) { i in
                let a = Double(i) / 5 * 2 * .pi - .pi / 2
                let s = prog(t, 15.4, 16.0)
                Image(systemName: "sparkle")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.lemon)
                    .opacity(s > 0 && s < 1 ? 1 - s : 0)
                    .position(x: 470 + cos(a) * (120 + 120 * s), y: 600 + sin(a) * (120 + 120 * s))
            }
        }
    }

    private var button: some View {
        let appear = pop(t, 15.9, 0.45)
        let press = prog(t, 16.55, 16.85)
        let squish = press > 0 && press < 1 ? 1 - 0.14 * sin(.pi * press) : 1
        let burst = prog(t, 16.7, 17.3)
        return ZStack {
            ForEach(0..<10) { i in
                let a = Double(i) / 10 * 2 * .pi
                Capsule().fill(Color.brandRed)
                    .frame(width: 10, height: 40)
                    .rotationEffect(.radians(a + .pi / 2))
                    .offset(x: cos(a) * (130 + 90 * burst), y: sin(a) * (130 + 90 * burst))
                    .opacity(burst > 0 && burst < 1 ? 1 - burst : 0)
            }
            Circle().fill(Color.brandRed).frame(width: 240, height: 240)
                .overlay(Circle().stroke(Color.ink, lineWidth: 5))
            Poster(text: "I'M IN", size: 72, color: .cream)
        }
        .scaleEffect(appear * squish)
        .position(x: 790, y: 420)
    }
}

// MARK: - Scene 5a · Ice-breaker chat (18–21 s)

struct SceneChat: View {
    let t: Double
    var body: some View {
        ZStack {
            Color.canvas
            VStack(alignment: .leading, spacing: 4) {
                label("Ice-breaker", 30, .medium, Color.ink.opacity(0.6))
                Poster(text: "WHAT'S YOUR GO-TO SNACK AFTER SPORT?", size: 72)
            }
            .padding(.horizontal, 44).padding(.vertical, 30)
            .frame(width: 1360, alignment: .leading)
            .background(Color.lemon, in: RoundedRectangle(cornerRadius: 44))
            .overlay(alignment: .topTrailing) {
                buddy(.blob, .brandRed, .wave, headband: true)
                    .frame(width: 170, height: 170)
                    .offset(x: 40, y: -60)
            }
            .scaleEffect(pop(t, 18.1, 0.45))
            .position(x: W / 2, y: 210)

            row(.star, .lemon, "banana 🍌 always", at: 18.7, y: 450)
            row(.flower, .pink, "chips!! obviously", at: 19.2, y: 580, happy: false)
            row(.block, .sage, "gelato 😎", at: 19.7, y: 710)

            // Red answers on the right
            let p = pop(t, 20.2)
            HStack(spacing: 18) {
                Bubble(text: "all of the above 😂", fill: .ink, fg: .cream, size: 44)
                head(.blob, .brandRed, headband: true)
            }
            .scaleEffect(p, anchor: .trailing)
            .opacity(min(1, p * 2))
            .position(x: 1380, y: 840)

            label("Break the ice before you arrive.", 44, .semibold)
                .reveal(easeOut(prog(t, 18.4, 18.9)))
                .position(x: W / 2, y: 1000)
        }
        .frame(width: W, height: H)
    }

    private func head(_ shape: MascotShape, _ color: Color, headband: Bool = false, happy: Bool = true) -> some View {
        buddy(shape, color, .cheer, headband: headband, happy: happy)
            .padding(8)
            .frame(width: 110, height: 110)
            .background(Color.cream, in: Circle())
            .overlay(Circle().stroke(Color.ink, lineWidth: 3))
    }

    private func row(_ shape: MascotShape, _ color: Color, _ text: String,
                     at: Double, y: CGFloat, happy: Bool = true) -> some View {
        let p = pop(t, at)
        return HStack(spacing: 18) {
            head(shape, color, happy: happy)
            Bubble(text: text, fill: color, size: 44)
        }
        .scaleEffect(p, anchor: .leading)
        .opacity(min(1, p * 2))
        .topLeft(280, y - 55)
    }
}

// MARK: - Scene 5b · Together at the hall (21–24 s)

struct SceneTogether: View {
    let t: Double
    private let ground: CGFloat = 900
    private let xs: [CGFloat] = [420, 780, 1140, 1500]

    var body: some View {
        ZStack {
            Color.canvas
            Rectangle().fill(Color(hex: 0xDDB98F)).frame(width: W, height: 460).position(x: W / 2, y: 850)
            Ellipse().stroke(Color.cream, lineWidth: 10).frame(width: 1500, height: 300).position(x: W / 2, y: 930)
            Rectangle().fill(Color.ink).frame(width: W, height: 5).position(x: W / 2, y: 620)

            Poster(text: "NEVER WALK IN ALONE.", size: 160)
                .scaleEffect(0.9 + 0.1 * pop(t, 21.15, 0.4))
                .opacity(prog(t, 21.1, 21.35))
                .position(x: W / 2, y: 200)
            label("The next day · Open Sport Vevey", 42, .semibold, .softText)
                .reveal(easeOut(prog(t, 21.4, 21.8)), dy: 20)
                .position(x: W / 2, y: 320)

            ForEach(0..<4) { i in
                let size: CGFloat = 320
                let jump = abs(sin((t - 21) * 5.5 + Double(i) * 0.9)) * 55
                let enter = easeOut(prog(t, 21.0 + Double(i) * 0.06, 21.4 + Double(i) * 0.06))
                cast(i)
                    .frame(width: size, height: size)
                    .offset(x: (i < 2 ? -1 : 1) * 300 * (1 - enter), y: -jump)
                    .position(x: xs[i], y: ground - 0.93 * size + size / 2)
            }

            ball

            Wipe(p: prog(t, 24.75, 25.2), color: .brandRed, at: CGPoint(x: W / 2, y: H / 2))
        }
        .frame(width: W, height: H)
    }

    private func cast(_ i: Int) -> Mascot {
        switch i {
        case 0: buddy(.blob, .brandRed, .cheer, headband: true)
        case 1: buddy(.star, .lemon)
        case 2: buddy(.flower, .pink, happy: false)
        default: buddy(.block, .sage)
        }
    }

    private var ball: some View {
        let path: [CGFloat] = [xs[0], xs[1], xs[2], xs[3], xs[2], xs[1]]
        let u = max(0, (t - 21.5) / 0.55)
        let k = Int(floor(u)), f = u - floor(u)
        let a = path[k % 6], b = path[(k + 1) % 6]
        let x = a + (b - a) * CGFloat(f)
        let y = 580 - 150 * sin(.pi * f)
        return ZStack {
            Circle().fill(Color.tangerine)
            Circle().stroke(Color.ink, lineWidth: 4)
            Rectangle().fill(Color.ink).frame(width: 4)
            Rectangle().fill(Color.ink).frame(height: 4)
        }
        .frame(width: 84, height: 84)
        .clipShape(Circle())
        .rotationEffect(.degrees(t * 360))
        .opacity(t > 21.5 ? 1 : 0)
        .position(x: x, y: y)
    }
}

// MARK: - Scene 6 · End card (24–30 s)

struct SceneEnd: View {
    let t: Double
    var body: some View {
        ZStack {
            Color.brandRed
            buddy(.blob, .cream, .cheer, headband: true)
                .frame(width: 470, height: 470)
                .scaleEffect(x: 1, y: 1 + 0.03 * sin((t - 24) * 7), anchor: .bottom)
                .scaleEffect(pop(t, 24.2, 0.55), anchor: .bottom)
                .position(x: W / 2, y: 390)
            Poster(text: "NO PLANS? NOW YOU DO.", size: 150, color: .cream)
                .scaleEffect(0.92 + 0.08 * easeOut(prog(t, 24.8, 25.3)))
                .opacity(prog(t, 24.8, 25.1))
                .position(x: W / 2, y: 760)
            Text("WYDUP  ·  RIVIERA  ·  13–19")
                .font(.system(size: 44, weight: .bold)).tracking(4)
                .foregroundStyle(Color.cream).fixedSize()
                .reveal(easeOut(prog(t, 25.5, 25.9)), dy: 20)
                .position(x: W / 2, y: 878)
            Color.ink.opacity(prog(t, 29.5, 30.0))
        }
        .frame(width: W, height: H)
    }
}

// MARK: - Timeline

struct Frame: View {
    let t: Double
    var body: some View {
        Group {
            // Later scenes keep their own clocks; the offsets slot them into the faster intro.
            if t < 6.8 { SceneIntro(t: t) }
            else if t < 11.0 { ScenePhone(t: t + 2.2) }
            else if t < 16.2 { SceneGoing(t: t + 2.0) }
            else if t < 19.8 { SceneChat(t: t + 1.8) }
            else if t < 24.0 { SceneTogether(t: t + 1.2) }
            else { SceneEnd(t: t) }
        }
        .frame(width: W, height: H)
        .clipped()
    }
}

// MARK: - Rendering

/// 1 = 1080p, 2 = 4K (the layout stays in 1920×1080 points and is rendered at 2× pixels).
nonisolated(unsafe) var renderScale: CGFloat = 1

@MainActor func image(at t: Double) -> CGImage {
    let r = ImageRenderer(content: Frame(t: t).environment(\.colorScheme, .light))
    r.scale = renderScale
    r.proposedSize = ProposedViewSize(width: W, height: H)
    return r.cgImage!
}

func writePNG(_ img: CGImage, _ path: String) {
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, img, nil)
    CGImageDestinationFinalize(dest)
}

@MainActor func renderVideo(to path: String) throws {
    let url = URL(fileURLWithPath: path)
    try? FileManager.default.removeItem(at: url)
    let pw = Int(W * renderScale), ph = Int(H * renderScale)
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: pw, AVVideoHeightKey: ph,
        AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: renderScale > 1 ? 45_000_000 : 14_000_000,
                                          AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel],
    ])
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
        kCVPixelBufferWidthKey as String: pw, kCVPixelBufferHeightKey as String: ph,
    ])
    writer.add(input)
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)

    let frames = Int(DURATION * Double(FPS))
    for f in 0..<frames {
        let cg = image(at: Double(f) / Double(FPS))
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.002) }
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &pb)
        guard let buf = pb else { fatalError("no pixel buffer") }
        CVPixelBufferLockBaseAddress(buf, [])
        let ctx = CGContext(data: CVPixelBufferGetBaseAddress(buf), width: pw, height: ph,
                            bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buf),
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: pw, height: ph))
        CVPixelBufferUnlockBaseAddress(buf, [])
        adaptor.append(buf, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(FPS)))
        if f % 30 == 0 { print("frame \(f)/\(frames)"); fflush(stdout) }
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    if writer.status != .completed { print("FAILED: \(String(describing: writer.error))"); exit(1) }
    print("wrote \(path)")
}

@main struct Main {
    @MainActor static func main() {
        let args = CommandLine.arguments
        let mode = args.count > 1 ? args[1] : "stills"
        let out = args.count > 2 ? args[2] : "."
        if mode == "stills" {
            let times: [Double] = [1.1, 4.6, 5.75, 6.3, 8.4, 13.5, 17.5, 21.0, 27.0]
            for t in times {
                writePNG(image(at: t), "\(out)/t\(String(format: "%04.1f", t)).png")
            }
            print("stills done")
        } else {
            if mode == "video4k" { renderScale = 2 }
            do { try renderVideo(to: out) } catch { print("error: \(error)"); exit(1) }
        }
    }
}
