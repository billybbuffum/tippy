import Foundation

/// A point in the camp on its art-pixel grid: x and y from 0 to 128 across
/// the camp square, origin top-left (spec 09). Whole pixels, so placements
/// stay crisp and compare exactly.
public struct CampPoint: Hashable, Sendable, Codable {
    public let x: Int
    public let y: Int

    public init(x: Int, y: Int) {
        self.x = min(max(x, 0), CampGeometry.grid)
        self.y = min(max(y, 0), CampGeometry.grid)
    }

    /// The nearest grid point to a fraction of the camp square.
    public init(fractionX: Double, fractionY: Double) {
        self.init(x: Int((fractionX * Double(CampGeometry.grid)).rounded()), y: Int((fractionY * Double(CampGeometry.grid)).rounded()))
    }

    public var fractionX: Double { Double(x) / Double(CampGeometry.grid) }
    public var fractionY: Double { Double(y) / Double(CampGeometry.grid) }
}

/// Where a placed decoration is.
public enum CampSpot: Hashable, Sendable {
    /// Anywhere its kind may go: on the grass, in the pond.
    case point(CampPoint)
    /// A strand route, for string lights ("strand-pond", "strand-back").
    case route(String)
}

/// How much of the camp a decoration covers around its point, in art pixels.
/// In the world (spec 06) a decoration is drawn `size` pixels square centred
/// on its point; its art stands on a line `base` pixels below the point and
/// reaches `above` pixels over it and `halfWidth` to each side. The rules use
/// this, not just the point, so what she sees is what's checked: a plant
/// whose middle is on the grass but whose feet are in the water is in the
/// water.
public struct Footprint: Hashable, Sendable {
    /// The square the art is drawn in.
    public let size: Int
    /// How far the art reaches to each side of the point.
    public let halfWidth: Int
    /// How far the art reaches above the point.
    public let above: Int
    /// Where the art stands: this far below the point.
    public let base: Int
    /// How wide it stands on the ground, to each side of the point.
    public let footHalfWidth: Int

    /// A decoration: 40 pixels square, its art standing 13 pixels below the
    /// middle (the sprites are painted to stand on row 53 of 64).
    public static let decoration = Footprint(size: 40, halfWidth: 16, above: 16, base: 13, footHalfWidth: 10)
    /// A willow, the one showpiece: 48 pixels square, on a mound of soil 18
    /// pixels below its middle, its crown reaching 22 above.
    public static let willow = Footprint(size: 48, halfWidth: 21, above: 22, base: 18, footHalfWidth: 10)

    /// The footprint an item is drawn with.
    public static func of(_ itemID: String) -> Footprint {
        CampCatalog.grows(itemID) ? .willow : .decoration
    }
}

/// Where decorations may go in the camp (spec 09). Free placement with a few
/// rules, so the camp stays cozy rather than cluttered, judged by what's drawn
/// (`Footprint`):
/// - ground and light decorations stand on the grass, not in the pond: the
///   line they stand on is on dry ground across its width;
/// - water decorations float in the pond, away from its edge;
/// - nothing sits in the keep-clear zones: the pets (the lead, and a
///   companion beside it), the nest and the pet's speech bubble;
/// - everything is drawn on screen: it stands above the bottom band the
///   signpost covers on small phones, stays within the world's sides, and
///   rises no more than a few pixels over the camp's top edge (over the
///   treeline, under the HUD);
/// - at most `maxOut` decorations are out at once.
/// A point that breaks a rule is nudged to the nearest one that doesn't.
public enum CampGeometry {
    /// Art pixels across the camp square.
    public static let grid = 128
    /// Decorations out at once.
    public static let maxOut = 12

    /// The pond, an ellipse (the camp art is painted to match).
    static let pondCenter = (x: 64.0, y: 53.8)
    static let pondRadius = (x: 39.7, y: 16.6)
    /// How far out from the water's edge a decoration's feet must be.
    static let bankMargin = 1.05

    /// Areas no decoration's centre may be in, as (x, y, width, height) in art
    /// pixels: around the pets (the lead at its spot, or stepped left with a
    /// companion in front to its right), the nest, and the speech bubble.
    static let keepClear: [(x: Double, y: Double, w: Double, h: Double)] = [
        (38, 62, 68, 56),   // the pets
        (23, 82, 21, 26),   // the nest
        (38, 54, 52, 13),   // the speech bubble, just above the lead's head
    ]

    /// Where what's drawn may reach, in art pixels of the camp square. The
    /// world is 132 pixels wide with the camp 2 in from each side; the bottom 8
    /// can sit under the signpost on the smallest phones; above the top edge
    /// is the treeline, with the HUD a little higher.
    static let drawnBounds = (minX: -2, maxX: 130, minY: -4, maxY: 120)

    /// Where in the pond a water decoration may float: not too near the edge.
    static func inPond(_ point: CampPoint, margin: Double) -> Bool {
        inPond(x: Double(point.x), y: Double(point.y), margin: margin)
    }

    static func inPond(x: Double, y: Double, margin: Double) -> Bool {
        let dx = (x - pondCenter.x) / (pondRadius.x * margin)
        let dy = (y - pondCenter.y) / (pondRadius.y * margin)
        return dx * dx + dy * dy <= 1
    }

    static func inKeepClear(_ point: CampPoint) -> Bool {
        keepClear.contains { zone in
            Double(point.x) >= zone.x && Double(point.x) <= zone.x + zone.w
                && Double(point.y) >= zone.y && Double(point.y) <= zone.y + zone.h
        }
    }

    /// Whether something with this footprint at `point` stands on dry ground:
    /// the line it stands on is clear of the water, across its feet.
    public static func standsOnDryGround(_ point: CampPoint, footprint: Footprint = .decoration) -> Bool {
        let y = Double(point.y + footprint.base)
        return [-footprint.footHalfWidth, 0, footprint.footHalfWidth].allSatisfy { dx in
            !inPond(x: Double(point.x + dx), y: y, margin: bankMargin)
        }
    }

    /// Whether everything drawn for something with this footprint at `point`
    /// is on screen, clear of the dock and the signpost.
    public static func isDrawnOnScreen(_ point: CampPoint, footprint: Footprint = .decoration) -> Bool {
        point.x - footprint.halfWidth >= drawnBounds.minX
            && point.x + footprint.halfWidth <= drawnBounds.maxX
            && point.y - footprint.above >= drawnBounds.minY
            && point.y + footprint.base <= drawnBounds.maxY
    }

    /// Whether a decoration of this kind, drawn with this footprint, may stand
    /// at `point`.
    public static func allows(_ kind: SlotKind, at point: CampPoint, footprint: Footprint = .decoration) -> Bool {
        guard isDrawnOnScreen(point, footprint: footprint) else { return false }
        guard !inKeepClear(point) else { return false }
        switch kind {
        case .water: return inPond(point, margin: 0.8)
        case .ground, .light: return standsOnDryGround(point, footprint: footprint)
        case .strand: return false
        }
    }

    /// Whether this item may stand at `point`.
    public static func allows(_ item: CatalogItem, at point: CampPoint) -> Bool {
        allows(item.kind, at: point, footprint: .of(item.id))
    }

    /// The nearest point to `point` where `kind` may stand, searching outward
    /// ring by ring (nearest first, then top-left first, so it's deterministic).
    /// Nil only for a strand, which hangs on a route instead.
    public static func nearestAllowed(_ kind: SlotKind, to point: CampPoint, footprint: Footprint = .decoration) -> CampPoint? {
        guard kind != .strand else { return nil }
        if allows(kind, at: point, footprint: footprint) { return point }
        for radius in 1...grid {
            var best: (CampPoint, Int)?
            for dy in -radius...radius {
                for dx in -radius...radius where max(abs(dx), abs(dy)) == radius {
                    let candidate = CampPoint(x: point.x + dx, y: point.y + dy)
                    guard candidate.x == point.x + dx, candidate.y == point.y + dy,
                          allows(kind, at: candidate, footprint: footprint) else { continue }
                    let distance = dx * dx + dy * dy
                    if best == nil || distance < best!.1 { best = (candidate, distance) }
                }
            }
            if let best { return best.0 }
        }
        return nil
    }

    /// The nearest point to `point` where this item may stand.
    public static func nearestAllowed(_ item: CatalogItem, to point: CampPoint) -> CampPoint? {
        nearestAllowed(item.kind, to: point, footprint: .of(item.id))
    }

    /// Where a newly placed decoration goes when she hasn't picked a point:
    /// the first of the familiar spots for its kind that's free, else the
    /// nearest allowed point to the middle of its zone.
    public static func suggestedPoint(for kind: SlotKind, footprint: Footprint = .decoration, avoiding taken: [CampPoint]) -> CampPoint? {
        let candidates: [CampPoint]
        switch kind {
        case .water: candidates = ["water-1", "water-2"].compactMap { legacyPoints[$0] } + [CampPoint(x: 64, y: 50)]
        case .light: candidates = ["light-1", "light-2"].compactMap { legacyPoints[$0] }
        case .ground: candidates = ["ground-1", "ground-5", "ground-2", "ground-4", "ground-3"].compactMap { legacyPoints[$0] }
        case .strand: return nil
        }
        func isFree(_ point: CampPoint) -> Bool {
            taken.allSatisfy { abs($0.x - point.x) > 10 || abs($0.y - point.y) > 10 }
        }
        for candidate in candidates {
            if let allowed = nearestAllowed(kind, to: candidate, footprint: footprint), isFree(allowed) { return allowed }
        }
        let middle = kind == .water ? CampPoint(x: 64, y: 54) : CampPoint(x: 20, y: 40)
        return nearestAllowed(kind, to: middle, footprint: footprint)
    }

    /// The fixed spots of the first camp (spec 02), for converting placements
    /// saved before free placement: each keeps exactly where it was.
    static let legacyPoints: [String: CampPoint] = [
        "light-1": CampPoint(fractionX: 0.14, fractionY: 0.18),
        "light-2": CampPoint(fractionX: 0.86, fractionY: 0.18),
        "water-1": CampPoint(fractionX: 0.38, fractionY: 0.40),
        "water-2": CampPoint(fractionX: 0.64, fractionY: 0.44),
        "ground-1": CampPoint(fractionX: 0.10, fractionY: 0.62),
        "ground-2": CampPoint(fractionX: 0.20, fractionY: 0.88),
        "ground-3": CampPoint(fractionX: 0.50, fractionY: 0.92),
        "ground-4": CampPoint(fractionX: 0.80, fractionY: 0.88),
        "ground-5": CampPoint(fractionX: 0.90, fractionY: 0.62),
    ]

    /// A placement saved against a fixed spot, as a spot of today's kind.
    public static func spot(forLegacySlot slotID: String) -> CampSpot? {
        if CampCatalog.route(slotID) != nil { return .route(slotID) }
        return legacyPoints[slotID].map { .point($0) }
    }
}

extension CampSpot: Codable {
    enum CodingKeys: String, CodingKey {
        case x, y, route
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let route = try c.decodeIfPresent(String.self, forKey: .route) {
            self = .route(route)
        } else {
            self = .point(CampPoint(x: try c.decode(Int.self, forKey: .x), y: try c.decode(Int.self, forKey: .y)))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .point(let point):
            try c.encode(point.x, forKey: .x)
            try c.encode(point.y, forKey: .y)
        case .route(let route):
            try c.encode(route, forKey: .route)
        }
    }
}
