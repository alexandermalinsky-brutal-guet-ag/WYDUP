import SwiftUI

// MARK: - WYDUP mascots
// Flat-coloured characters with happy faces and thin black-line arms and legs.
// One per interest, so every plan has its own little buddy.

enum MascotShape { case blob, star, flower, ball, block }
enum MascotPose { case cheer, wave, chill }

struct Mascot: View {
    var shape: MascotShape
    var color: Color
    var pose: MascotPose = .cheer
    var headband = false
    var happyEyes = true
    var animated = true
    var showGround = true

    @State private var bounce = false

    var body: some View {
        ZStack {
            if showGround {
                Canvas { ctx, size in
                    let lw = max(1.4, size.width * 0.02)
                    var g = Path()
                    let y = size.height * 0.93
                    g.move(to: CGPoint(x: size.width * 0.16, y: y))
                    g.addLine(to: CGPoint(x: size.width * 0.84, y: y))
                    ctx.stroke(g, with: .color(.ink), style: StrokeStyle(lineWidth: lw, lineCap: .round))
                }
            }
            Canvas { ctx, size in draw(in: ctx, size: size) }
                .scaleEffect(x: bounce ? 0.98 : 1.0, y: bounce ? 1.04 : 0.97, anchor: .bottom)
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { bounce = true }
        }
        .accessibilityHidden(true)
    }

    // MARK: Drawing

    private func draw(in ctx: GraphicsContext, size: CGSize) {
        let w = size.width, h = size.height
        let lw = max(1.4, w * 0.022)
        let ink = GraphicsContext.Shading.color(.ink)
        let line = StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round)

        let tall = shape == .blob
        let bw = w * (tall ? 0.42 : 0.48)
        let bh = h * (tall ? 0.54 : 0.48)
        let cx = w / 2
        let cy = h * 0.42
        let body = CGRect(x: cx - bw / 2, y: cy - bh / 2, width: bw, height: bh)
        let groundY = h * 0.93

        // Legs (behind the body)
        for side in [-1.0, 1.0] {
            var leg = Path()
            let hip = CGPoint(x: cx + side * bw * 0.16, y: body.maxY - bh * 0.1)
            let ankle = CGPoint(x: cx + side * bw * 0.2, y: groundY)
            leg.move(to: hip)
            leg.addLine(to: ankle)
            leg.addLine(to: CGPoint(x: ankle.x + side * bw * 0.16, y: groundY))
            ctx.stroke(leg, with: ink, style: line)
        }

        // Arms (behind the body)
        for side in [-1.0, 1.0] {
            let shoulder = CGPoint(x: cx + side * bw * 0.4, y: cy + bh * 0.04)
            let up: Bool
            switch pose {
            case .cheer: up = true
            case .wave: up = side < 0
            case .chill: up = false
            }
            let hand = up
                ? CGPoint(x: cx + side * bw * 0.98, y: cy - bh * 0.58)
                : CGPoint(x: cx + side * bw * 0.86, y: cy + bh * 0.48)
            let control = up
                ? CGPoint(x: cx + side * bw * 1.0, y: cy + bh * 0.02)
                : CGPoint(x: cx + side * bw * 0.82, y: cy - bh * 0.06)
            var arm = Path()
            arm.move(to: shoulder)
            arm.addQuadCurve(to: hand, control: control)
            ctx.stroke(arm, with: ink, style: line)
            // little three-finger hand
            for f in [-1.0, 0.0, 1.0] {
                var finger = Path()
                finger.move(to: hand)
                let dir: CGFloat = up ? -1 : 1
                finger.addLine(to: CGPoint(x: hand.x + side * lw * 1.4 + f * lw * 1.3,
                                           y: hand.y + dir * lw * 2.2))
                ctx.stroke(finger, with: ink, style: StrokeStyle(lineWidth: lw * 0.8, lineCap: .round))
            }
        }

        // Body
        let bodyPath = shapePath(in: body)
        ctx.fill(bodyPath, with: .color(color))
        if shape == .star {
            // Round off the star's points.
            ctx.stroke(bodyPath, with: .color(color), style: StrokeStyle(lineWidth: bw * 0.12, lineJoin: .round))
        }

        if headband {
            let bandY = body.minY + bh * 0.16
            let band = CGRect(x: body.minX - lw * 0.4, y: bandY, width: bw + lw * 0.8, height: bh * 0.09)
            ctx.fill(Path(band), with: .color(.cream))
            ctx.stroke(Path(band), with: ink, style: StrokeStyle(lineWidth: lw * 0.9))
        }

        // Face
        let faceY = shape == .star ? cy + bh * 0.02 : cy - bh * 0.04
        let e = bw * 0.085
        for side in [-1.0, 1.0] {
            let ex = cx + side * bw * 0.15
            if happyEyes {
                var eye = Path()
                eye.move(to: CGPoint(x: ex - e, y: faceY))
                eye.addQuadCurve(to: CGPoint(x: ex + e, y: faceY), control: CGPoint(x: ex, y: faceY - e * 1.7))
                ctx.stroke(eye, with: ink, style: StrokeStyle(lineWidth: lw * 0.95, lineCap: .round))
            } else {
                ctx.fill(Path(ellipseIn: CGRect(x: ex - e * 0.6, y: faceY - e * 0.6, width: e * 1.2, height: e * 1.2)), with: ink)
            }
        }
        var mouth = Path()
        mouth.move(to: CGPoint(x: cx - e * 0.9, y: faceY + e * 1.3))
        mouth.addQuadCurve(to: CGPoint(x: cx + e * 0.9, y: faceY + e * 1.3), control: CGPoint(x: cx, y: faceY + e * 2.6))
        ctx.stroke(mouth, with: ink, style: StrokeStyle(lineWidth: lw * 0.95, lineCap: .round))
    }

    private func shapePath(in r: CGRect) -> Path {
        switch shape {
        case .blob:
            return Path(roundedRect: r, cornerRadius: r.width / 2)
        case .ball:
            let d = min(r.width, r.height) * 1.05
            return Path(ellipseIn: CGRect(x: r.midX - d / 2, y: r.midY - d / 2, width: d, height: d))
        case .block:
            return Path(roundedRect: r, cornerRadius: r.width * 0.28)
        case .star:
            var p = Path()
            let outer = r.width * 0.62, inner = outer * 0.56
            let c = CGPoint(x: r.midX, y: r.midY + r.height * 0.04)
            for i in 0..<10 {
                let angle = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5
                let rad = i.isMultiple(of: 2) ? outer : inner
                let pt = CGPoint(x: c.x + cos(angle) * rad, y: c.y + sin(angle) * rad)
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
            return p
        case .flower:
            var p = Path()
            let c = CGPoint(x: r.midX, y: r.midY)
            let petal = r.width * 0.25, dist = r.width * 0.33
            for i in 0..<8 {
                let a = CGFloat(i) * .pi / 4
                let pc = CGPoint(x: c.x + cos(a) * dist, y: c.y + sin(a) * dist)
                p.addEllipse(in: CGRect(x: pc.x - petal, y: pc.y - petal, width: petal * 2, height: petal * 2))
            }
            p.addEllipse(in: CGRect(x: c.x - dist, y: c.y - dist, width: dist * 2, height: dist * 2))
            return p
        }
    }
}

// MARK: - One buddy per interest

extension Interest {
    var mascotShape: MascotShape {
        switch self {
        case .sports, .skating: .blob
        case .music, .outdoors: .star
        case .art, .film: .flower
        case .photography, .food: .ball
        case .games, .study: .block
        }
    }

    var mascotPose: MascotPose {
        switch self {
        case .sports, .music, .art, .food, .outdoors: .cheer
        case .photography, .study, .skating: .wave
        case .games, .film: .chill
        }
    }
}

struct InterestMascot: View {
    let interest: Interest
    var color: Color? = nil
    var animated = true
    var showGround = true

    var body: some View {
        Mascot(shape: interest.mascotShape,
               color: color ?? interest.color,
               pose: interest.mascotPose,
               headband: interest == .sports,
               happyEyes: interest != .photography && interest != .film,
               animated: animated,
               showGround: showGround)
    }
}

// MARK: - App logo

/// The WYDUP logo: the cheering cream buddy with a headband, on a brand-red disc.
struct AppLogo: View {
    var size: CGFloat = 48
    var animated = false

    var body: some View {
        ZStack {
            Circle().fill(Color.brandRed)
            Mascot(shape: .blob, color: .cream, pose: .cheer, headband: true,
                   animated: animated, showGround: false)
                .padding(size * 0.06)
                .offset(y: size * 0.04)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityLabel(Text("WYDUP logo"))
    }
}
