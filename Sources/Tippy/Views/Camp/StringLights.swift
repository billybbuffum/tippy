import SwiftUI
import TippyRewards

/// A route a strand of lights hangs along: between two posts, sagging in the
/// middle. Coordinates are fractions of the camp square, like `CampLayout`.
struct StrandRoute {
    /// Where the wire is tied at each post.
    let from: CGPoint
    let to: CGPoint
    /// How far the middle hangs below the line between the posts.
    let sag: CGFloat
    /// How tall the posts are, down to the ground.
    let postHeight: CGFloat

    /// A point along the wire, 0 at `from` and 1 at `to`.
    func point(at t: CGFloat) -> CGPoint {
        CGPoint(
            x: from.x + (to.x - from.x) * t,
            y: from.y + (to.y - from.y) * t + sag * 4 * t * (1 - t)
        )
    }

    var middle: CGPoint { point(at: 0.5) }
}

extension CampLayout {
    /// The routes string lights can hang on (spec 02, strands): one across the
    /// pond, posts on either shore, sagging low over the water; one along the
    /// back of the camp, above the light spots.
    static func strand(for slotID: String) -> StrandRoute? {
        switch slotID {
        case "strand-pond":
            return StrandRoute(from: CGPoint(x: 0.1, y: 0.33), to: CGPoint(x: 0.9, y: 0.33), sag: 0.08, postHeight: 0.13)
        case "strand-back":
            return StrandRoute(from: CGPoint(x: 0.04, y: 0.08), to: CGPoint(x: 0.96, y: 0.08), sag: 0.07, postHeight: 0.13)
        default:
            return nil
        }
    }
}

/// String lights strung along a route, drawn on the scene's art-pixel grid:
/// two wooden posts, a sagging wire, a row of bulbs that glow brighter at dusk
/// and night, in her chosen colours. When motion is allowed and they're on, the
/// bulbs come on one by one as the scene appears, then play her chosen effect
/// (steady, twinkle, flashing, chasing, glow); under Reduce Motion and in demo
/// mode they're simply, steadily on.
struct StringLightsStrand: View {
    let route: StrandRoute
    let isDusk: Bool
    let animates: Bool
    /// On, off or at dusk; the colours; the effect (her choice, saved with the camp).
    var settings: LightSettings = .standard

    /// When the scene appeared, on the monotonic uptime clock (only elapsed
    /// time matters here, never the time of day).
    @State private var litAt = ProcessInfo.processInfo.systemUptime

    var body: some View {
        Group {
            if animates {
                TimelineView(.animation(minimumInterval: 1.0 / 20)) { _ in
                    strand(elapsed: ProcessInfo.processInfo.systemUptime - litAt)
                }
            } else {
                strand(elapsed: nil)
            }
        }
        .onAppear { litAt = ProcessInfo.processInfo.systemUptime }
        .allowsHitTesting(false)
    }

    /// `elapsed` since the scene appeared, or nil for still, fully lit bulbs.
    private func strand(elapsed: TimeInterval?) -> some View {
        Canvas { context, size in
            let side = size.width
            let px = side / 128
            func at(_ unit: CGPoint) -> CGPoint { CGPoint(x: unit.x * side, y: unit.y * side) }
            func cell(_ point: CGPoint, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                let x = (point.x / px).rounded(.down) * px
                let y = (point.y / px).rounded(.down) * px
                context.fill(Path(CGRect(x: x, y: y, width: w * px, height: h * px)), with: .color(color))
            }

            // The posts, wood with a plum outline, from the tie down to the ground.
            for end in [route.from, route.to] {
                let top = at(end)
                let height = (route.postHeight * side / px).rounded()
                cell(CGPoint(x: top.x - 2 * px, y: top.y - px), 4, height + 1, PixelPalette.plum)
                cell(CGPoint(x: top.x - px, y: top.y), 2, height - 1, PixelPalette.wood)
                cell(CGPoint(x: top.x - px, y: top.y), 1, height - 1, PixelPalette.woodLight)
                cell(CGPoint(x: top.x - 3 * px, y: top.y - 2 * px), 6, 2, PixelPalette.plum)
                cell(CGPoint(x: top.x - 2 * px, y: top.y - px), 4, 1, PixelPalette.woodDark)
            }

            // The wire, one art pixel at a time.
            let span = abs(route.to.x - route.from.x) * 128
            let steps = max(Int(span.rounded()), 2)
            for index in 0...steps {
                cell(at(route.point(at: CGFloat(index) / CGFloat(steps))), 1, 1, PixelPalette.plum)
            }

            // The bulbs, hanging just under the wire.
            let count = max(Int((span / 10).rounded()), 5)
            let night = isDusk
            let lit = settings.isLit(atDusk: isDusk)
            let palette = settings.colors.bulbs
            for index in 0..<count {
                let t = (CGFloat(index) + 0.5) / CGFloat(count)
                let tie = at(route.point(at: t))
                let color = palette[index % palette.count]
                var brightness: Double = lit ? 1 : 0
                if lit, let elapsed {
                    // On one by one, then her chosen effect.
                    let on = elapsed - 0.25 - Double(index) * 0.12
                    brightness = on < 0 ? 0.15 : min(1, 0.15 + on * 4)
                    if on > 0.3 { brightness *= settings.effect.brightness(bulb: index, of: count, at: elapsed) }
                }
                if brightness > 0.2 {
                    let radius = (night ? 7.0 : 4.0) * px
                    let center = CGPoint(x: tie.x + px / 2, y: tie.y + 2.5 * px)
                    let glow = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                    context.fill(glow, with: .radialGradient(
                        Gradient(colors: [color.opacity((night ? 0.6 : 0.22) * brightness), color.opacity(0)]),
                        center: center, startRadius: 0, endRadius: radius
                    ))
                }
                // A cap, then a 3 × 3 bulb with a glint.
                cell(CGPoint(x: tie.x - px, y: tie.y), 3, 1, PixelPalette.woodDark)
                cell(CGPoint(x: tie.x - px, y: tie.y + px), 3, 3, lit ? color.opacity(0.35 + 0.65 * brightness) : color.opacity(0.3))
                cell(CGPoint(x: tie.x - px, y: tie.y + 3 * px), 3, 1, PixelPalette.plum.opacity(0.35))
                if brightness > 0.6 {
                    cell(CGPoint(x: tie.x - px, y: tie.y + px), 1, 1, Color.white.opacity(0.85))
                }
            }
        }
    }
}

extension LightSettings.Colors {
    var name: String {
        switch self {
        case .rainbow: return "Rainbow"
        case .warmWhite: return "Warm white"
        case .coolWhite: return "Cool white"
        case .holiday: return "Holiday"
        case .pastel: return "Pastel"
        case .ocean: return "Ocean"
        }
    }

    /// The bulbs' colours, repeated along the strand.
    var bulbs: [Color] {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }
        switch self {
        case .rainbow: return [c(1.0, 0.84, 0.42), c(1.0, 0.66, 0.48), c(0.98, 0.6, 0.7), c(0.62, 0.9, 0.78), c(0.66, 0.82, 1.0)]
        case .warmWhite: return [c(1.0, 0.87, 0.62)]
        case .coolWhite: return [c(0.9, 0.95, 1.0)]
        case .holiday: return [c(0.95, 0.34, 0.3), c(0.42, 0.8, 0.44), c(1.0, 0.82, 0.36)]
        case .pastel: return [c(1.0, 0.76, 0.86), c(0.82, 0.76, 1.0), c(0.72, 0.95, 0.85), c(1.0, 0.95, 0.66)]
        case .ocean: return [c(0.45, 0.8, 0.96), c(0.42, 0.9, 0.8), c(0.6, 0.7, 1.0)]
        }
    }
}

extension LightSettings.Effect {
    var name: String {
        switch self {
        case .steady: return "Steady"
        case .twinkle: return "Twinkle"
        case .flashing: return "Flashing"
        case .chasing: return "Chasing"
        case .glow: return "Glow"
        }
    }

    /// How bright a bulb is at `time` seconds in, 0...1 (applied once it's on).
    func brightness(bulb index: Int, of count: Int, at time: Double) -> Double {
        switch self {
        case .steady:
            return 1
        case .twinkle:
            // A slow wave along the strand.
            return 0.78 + 0.22 * sin(time * 2.1 + Double(index) * 0.9)
        case .flashing:
            // All together, on and off a little faster than once a second.
            return Int(time * 1.5).isMultiple(of: 2) ? 1 : 0.12
        case .chasing:
            // A bright run of bulbs racing along the strand and round again.
            let head = (time * 5).truncatingRemainder(dividingBy: Double(max(count, 1)))
            let behind = (head - Double(index) + Double(count)).truncatingRemainder(dividingBy: Double(max(count, 1)))
            return max(0.2, 1 - behind * 0.3)
        case .glow:
            // All breathing slowly together.
            return 0.35 + 0.65 * (0.5 + 0.5 * sin(time * 1.4))
        }
    }
}

extension LightSettings.Power {
    var name: String {
        switch self {
        case .on: return "On"
        case .off: return "Off"
        case .atDusk: return "At dusk"
        }
    }
}

extension LightSettings {
    /// What VoiceOver hears: "Off", or "On, warm white, flashing".
    var spoken: String {
        guard power != .off else { return "Off" }
        let parts = [power == .atDusk ? "On at dusk" : "On", colors.name.lowercased(), effect.name.lowercased()]
        return parts.joined(separator: ", ")
    }
}
