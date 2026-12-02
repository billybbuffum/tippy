import Foundation
import TippyModeration

/// How far a growing decoration has come (spec 10): the willow starts as a
/// seed and grows a stage at a time as she waters it, once a day, until it's a
/// full willow. Missed days only pause it; it never wilts.
public enum GrowthStage: Int, CaseIterable, Comparable, Sendable {
    case seed
    case sprout
    case sapling
    case young
    case full

    /// Waterings needed to reach each stage: about two weeks in all.
    public var waterings: Int {
        switch self {
        case .seed: return 0
        case .sprout: return 2
        case .sapling: return 5
        case .young: return 8
        case .full: return 12
        }
    }

    /// The stage reached after this many waterings.
    public static func after(_ waterings: Int) -> GrowthStage {
        allCases.last { waterings >= $0.waterings } ?? .seed
    }

    public static func < (lhs: GrowthStage, rhs: GrowthStage) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// A growing decoration's progress: how many days she has watered it, and
/// the last one (so it's watered at most once a day).
public struct PlantGrowth: Hashable, Sendable, Codable {
    public private(set) var waterings: Int
    public private(set) var lastWatered: LocalDate?

    public init(waterings: Int = 0, lastWatered: LocalDate? = nil) {
        self.waterings = max(0, min(waterings, GrowthStage.full.waterings))
        self.lastWatered = lastWatered
    }

    /// Already full grown: for one bought before growing existed.
    public static let grown = PlantGrowth(waterings: GrowthStage.full.waterings)

    public var stage: GrowthStage { GrowthStage.after(waterings) }

    public var isFullyGrown: Bool { stage == .full }

    /// Whether it would like water today: not full grown and not yet watered.
    public func isThirsty(on day: LocalDate) -> Bool {
        !isFullyGrown && lastWatered != day
    }

    /// Waterings still to go until the next stage.
    public var wateringsToNextStage: Int? {
        guard let next = GrowthStage(rawValue: stage.rawValue + 1) else { return nil }
        return next.waterings - waterings
    }

    mutating func water(on day: LocalDate) {
        waterings = min(waterings + 1, GrowthStage.full.waterings)
        lastWatered = day
    }
}

extension CampCatalog {
    /// Decorations that start small and grow as she waters them.
    public static let growing: Set<String> = ["willow-arch", "willow-2", "willow-3"]

    public static func grows(_ itemID: String) -> Bool { growing.contains(itemID) }
}

/// Two fully grown willows standing close side by side, their branches grown
/// together into an arch (spec 10).
public struct WillowArch: Hashable, Sendable {
    /// The willow on the left, and the one on the right.
    public let left: String
    public let right: String
}

extension CampGeometry {
    /// How far apart two willows' trunks may be, side to side, to arch
    /// together: far enough for a gap between their crowns for the arch to
    /// rise over, near enough for their branches to meet.
    public static let archSpan = 40...64
    /// How far apart they may be up and down.
    public static let archRise = 12
}

extension RewardsLedger {
    /// The arches between her willows: fully grown willows placed close side by
    /// side, each in at most one arch, closest pairs first.
    public var willowArches: [WillowArch] {
        let grown: [(id: String, point: CampPoint)] = placements.compactMap { id, spot in
            guard CampCatalog.grows(id), growth(of: id).isFullyGrown, case .point(let point) = spot else { return nil }
            return (id, point)
        }.sorted { $0.id < $1.id }
        var pairs: [(distance: Int, arch: WillowArch)] = []
        for (index, a) in grown.enumerated() {
            for b in grown[(index + 1)...] {
                let dx = abs(a.point.x - b.point.x)
                let dy = abs(a.point.y - b.point.y)
                guard CampGeometry.archSpan.contains(dx), dy <= CampGeometry.archRise else { continue }
                let (left, right) = a.point.x <= b.point.x ? (a.id, b.id) : (b.id, a.id)
                pairs.append((dx * dx + dy * dy, WillowArch(left: left, right: right)))
            }
        }
        var used = Set<String>()
        var arches: [WillowArch] = []
        for pair in pairs.sorted(by: { ($0.distance, $0.arch.left) < ($1.distance, $1.arch.left) }) {
            guard !used.contains(pair.arch.left), !used.contains(pair.arch.right) else { continue }
            used.insert(pair.arch.left)
            used.insert(pair.arch.right)
            arches.append(pair.arch)
        }
        return arches
    }
}
