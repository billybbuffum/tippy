import Foundation
import TippyModeration

/// The Rewards aggregate: every award she has earned and every weekly recap she
/// has seen. Its invariants:
/// - an award's coins are greater than 0 (`Award` guarantees it);
/// - keys are unique: recording a key that exists changes nothing;
/// - awards are never removed, so editing or deleting a day later never takes coins back;
/// - one recap per week; seeing it again only updates the next-week idea.
///
/// The camp (spec 02) adds:
/// - one of each decoration: buying an owned item is refused;
/// - a purchase is recorded only if the balance covers it, so it never goes negative;
/// - grants (decorations found on the Wander) are once per key and cost nothing;
/// - a placement puts an owned item where its kind may go (`CampGeometry`),
///   nudged to the nearest allowed point; an item is in at most one place; a
///   strand route holds one strand, so hanging another puts the first away;
/// - at most `CampGeometry.maxOut` decorations are out at once.
///
/// The balance (earned minus spent) and what she owns (bought plus granted) are
/// derived, never stored.
public struct RewardsLedger: Hashable, Sendable {
    /// 2: placements are free positions (spec 09) instead of fixed spots.
    public static let currentVersion = 2

    public enum Problem: Error, Equatable, Sendable {
        case unknownItem
        case notForSale
        case alreadyOwned
        case insufficientCoins
        case notOwned
        case unknownSlot
        case wrongSlotKind
        /// Twelve decorations are out already: put one away first.
        case campFull
        /// Only strands of lights have light settings.
        case notLights
        /// Only a growing decoration takes water.
        case doesNotGrow
        /// It's watered where it stands, so it has to be out in the camp.
        case notPlaced
        /// Once a day is enough.
        case alreadyWatered
        /// It's done growing.
        case fullyGrown
    }

    public private(set) var awards: [AwardKey: Award]
    /// Keyed by the week's start.
    public private(set) var recaps: [LocalDate: WeeklyRecap]
    /// Every shop purchase, oldest first.
    public private(set) var purchases: [Purchase]
    /// Decorations found on the Wander: `find:<landmark>` to item ID.
    public private(set) var grants: [AwardKey: String]
    /// Item ID to where it's placed.
    public private(set) var placements: [String: CampSpot]
    /// Item ID to how its lights shine, for strands she has changed.
    public private(set) var lightSettings: [String: LightSettings]
    /// Item ID to how far it has grown, for growing decorations she owns (spec 10).
    public private(set) var growth: [String: PlantGrowth]

    public init(
        awards: [Award] = [],
        recaps: [WeeklyRecap] = [],
        purchases: [Purchase] = [],
        grants: [AwardKey: String] = [:],
        placements: [String: CampSpot] = [:],
        lightSettings: [String: LightSettings] = [:],
        growth: [String: PlantGrowth] = [:]
    ) {
        // The first award for a key wins: it was recorded first.
        self.awards = Dictionary(awards.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        self.recaps = Dictionary(recaps.map { ($0.weekStart, $0) }, uniquingKeysWith: { first, _ in first })
        // Purchases are history: kept even if their item left the catalog.
        self.purchases = purchases
        self.grants = grants.filter { CampCatalog.item($0.value) != nil }
        self.placements = [:]
        self.lightSettings = [:]
        self.growth = [:]
        // Repair placements: a known, owned item where its kind may go (nudged
        // if it isn't quite), one strand per route, and no more than may be out.
        for itemID in placements.keys.sorted() {
            guard let spot = placements[itemID],
                  let item = CampCatalog.item(itemID),
                  owned.contains(itemID),
                  self.placements.count < CampGeometry.maxOut,
                  let fixed = RewardsLedger.resolve(spot, for: item),
                  !(item.kind == .strand && self.placements.values.contains(fixed)) else { continue }
            self.placements[itemID] = fixed
        }
        // Light settings only for strands she owns.
        for (itemID, settings) in lightSettings where CampCatalog.item(itemID)?.kind == .strand && owned.contains(itemID) {
            self.lightSettings[itemID] = settings
        }
        // Growth only for growing decorations she owns.
        for (itemID, progress) in growth where CampCatalog.grows(itemID) && owned.contains(itemID) {
            self.growth[itemID] = progress
        }
    }

    // MARK: Coins

    /// Every coin ever awarded.
    public var earned: Int { awards.values.reduce(0) { $0 + $1.coins } }

    /// Coins spent in the shop.
    public var spent: Int { purchases.reduce(0) { $0 + $1.price } }

    public var balance: Int { earned - spent }

    /// Records an award unless its key exists. Returns true if it was new.
    @discardableResult
    public mutating func record(_ award: Award) -> Bool {
        guard !hasAward(award.key) else { return false }
        awards[award.key] = award
        return true
    }

    public func hasAward(_ key: AwardKey) -> Bool { award(for: key) != nil }

    /// Coins added from the hidden tester section, so far.
    public var testerCoins: Int { awards.values.filter(\.key.isTester).reduce(0) { $0 + $1.coins } }

    /// Adds coins by hand for testing (the hidden tester section in Settings),
    /// as the next `tester:<n>` award. Returns it, or nil for a non-positive amount.
    @discardableResult
    public mutating func addTesterCoins(_ coins: Int, on day: LocalDate) -> Award? {
        let number = awards.keys.filter(\.isTester).count + 1
        guard let award = Award(key: .tester(number), coins: coins, earnedOn: day) else { return nil }
        return record(award) ? award : nil
    }

    public func award(for key: AwardKey) -> Award? {
        if let exact = awards[key] { return exact }
        guard let week = RewardWeek.week(for: key) else { return nil }
        return awards.values.sorted { $0.key < $1.key }.first { award in
            guard let recorded = RewardWeek.week(for: award.key) else { return false }
            return RewardWeek.matches(recorded, week)
        }
    }

    /// Daily awards belong to their logged date; a goal bonus belongs to the
    /// same reward week even after switching the calendar's first weekday.
    /// Coins her mindful moments earned in `week` (part of `coinsEarned(in:)`).
    public func mindfulCoins(in week: Week) -> Int {
        awards.values.filter { $0.key.isMindful && week.contains($0.earnedOn) }.reduce(0) { $0 + $1.coins }
    }

    public func coinsEarned(in week: Week) -> Int {
        awards.values.filter { award in
            if let recorded = RewardWeek.week(for: award.key) {
                return RewardWeek.matches(recorded, week)
            }
            return week.contains(award.earnedOn)
        }.reduce(0) { $0 + $1.coins }
    }

    // MARK: Camp

    /// Decorations she has: bought or found.
    public var owned: Set<String> { Set(purchases.map(\.itemID)).union(grants.values) }

    public func owns(_ itemID: String) -> Bool { owned.contains(itemID) }

    /// Buys a shop item. Refused if unknown, not sold, already owned, or more than the balance.
    public mutating func buy(_ itemID: String, at instant: Date) throws {
        guard let item = CampCatalog.item(itemID) else { throw Problem.unknownItem }
        guard item.inShop else { throw Problem.notForSale }
        guard !owns(itemID) else { throw Problem.alreadyOwned }
        guard balance >= item.price else { throw Problem.insufficientCoins }
        purchases.append(Purchase(itemID: itemID, price: item.price, at: instant))
    }

    /// Grants a found decoration, once per key. True if the grant was new.
    @discardableResult
    public mutating func grant(_ itemID: String, key: AwardKey) -> Bool {
        guard grants[key] == nil, CampCatalog.item(itemID) != nil else { return false }
        grants[key] = itemID
        return true
    }

    /// Places an owned item at a spot, and returns where it ended up: a point
    /// is nudged to the nearest one its kind may stand on. Placing a placed
    /// item moves it. A strand hangs only on a route, and replaces any strand
    /// already there (that one goes back to storage). Refused when twelve are
    /// out already and this one isn't one of them.
    @discardableResult
    public mutating func place(_ itemID: String, at spot: CampSpot) throws -> CampSpot {
        guard let item = CampCatalog.item(itemID) else { throw Problem.unknownItem }
        guard owns(itemID) else { throw Problem.notOwned }
        if case .route(let id) = spot, CampCatalog.route(id) == nil { throw Problem.unknownSlot }
        guard let fixed = RewardsLedger.resolve(spot, for: item) else { throw Problem.wrongSlotKind }
        guard placements[itemID] != nil || placements.count < CampGeometry.maxOut else { throw Problem.campFull }
        if case .route = fixed {
            for (other, otherSpot) in placements where otherSpot == fixed && other != itemID { placements[other] = nil }
        }
        placements[itemID] = fixed
        return fixed
    }

    /// Places an owned item where she hasn't picked a point: a familiar spot
    /// for its kind that's free, else the nearest open point. Not for strands,
    /// which she hangs on a route of her choice.
    @discardableResult
    public mutating func placeSuggested(_ itemID: String) throws -> CampSpot {
        guard let item = CampCatalog.item(itemID) else { throw Problem.unknownItem }
        let taken = placements.compactMap { id, spot -> CampPoint? in
            guard id != itemID, case .point(let point) = spot else { return nil }
            return point
        }
        guard let point = CampGeometry.suggestedPoint(for: item.kind, footprint: .of(item.id), avoiding: taken) else { throw Problem.wrongSlotKind }
        return try place(itemID, at: .point(point))
    }

    /// Puts a placed item away; it stays owned, in storage.
    public mutating func store(_ itemID: String) {
        placements[itemID] = nil
    }

    /// Where an item is placed, if it is.
    public func spot(of itemID: String) -> CampSpot? { placements[itemID] }

    /// The strand hanging on a route, if any.
    public func item(onRoute routeID: String) -> String? {
        placements.first { $0.value == .route(routeID) }?.key
    }

    /// How far a growing decoration has come; a new one is a seed.
    public func growth(of itemID: String) -> PlantGrowth {
        growth[itemID] ?? PlantGrowth()
    }

    /// Waters a growing decoration that's out in the camp, once a day. Returns
    /// its stage afterwards (the caller can tell when it grew a stage).
    @discardableResult
    public mutating func water(_ itemID: String, on day: LocalDate) throws -> GrowthStage {
        guard CampCatalog.item(itemID) != nil else { throw Problem.unknownItem }
        guard CampCatalog.grows(itemID) else { throw Problem.doesNotGrow }
        guard owns(itemID) else { throw Problem.notOwned }
        guard placements[itemID] != nil else { throw Problem.notPlaced }
        var progress = growth(of: itemID)
        guard !progress.isFullyGrown else { throw Problem.fullyGrown }
        guard progress.lastWatered != day else { throw Problem.alreadyWatered }
        progress.water(on: day)
        growth[itemID] = progress
        return progress.stage
    }

    /// How a strand of lights shines: what she chose, or the standard setting.
    public func lights(for itemID: String) -> LightSettings {
        lightSettings[itemID] ?? .standard
    }

    /// Changes how a strand of lights she owns shines.
    public mutating func setLights(_ settings: LightSettings, for itemID: String) throws {
        guard let item = CampCatalog.item(itemID) else { throw Problem.unknownItem }
        guard item.kind == .strand else { throw Problem.notLights }
        guard owns(itemID) else { throw Problem.notOwned }
        lightSettings[itemID] = settings
    }

    /// Owned items not placed anywhere, in catalog order.
    public func storedItems() -> [String] {
        CampCatalog.items.map(\.id).filter { owns($0) && placements[$0] == nil }
    }

    /// A spot made valid for an item: a point where its kind may stand (nudged
    /// if needed), or a known route for a strand. Nil when it can't go there.
    static func resolve(_ spot: CampSpot, for item: CatalogItem) -> CampSpot? {
        switch spot {
        case .route(let id):
            guard item.kind == .strand, CampCatalog.route(id) != nil else { return nil }
            return spot
        case .point(let point):
            guard item.kind != .strand, let allowed = CampGeometry.nearestAllowed(item, to: point) else { return nil }
            return .point(allowed)
        }
    }

    // MARK: Recaps

    /// Marks `week`'s recap seen. The first time keeps `at`; seeing it again only
    /// updates the idea.
    public mutating func markRecapSeen(_ week: Week, at instant: Date, nextWeekIdea: String?) {
        if var recap = recap(for: week) {
            recap.nextWeekIdea = WeeklyRecap.cleaned(nextWeekIdea)
            recaps[recap.weekStart] = recap
        } else {
            recaps[week.start] = WeeklyRecap(weekStart: week.start, seenAt: instant, nextWeekIdea: nextWeekIdea)
        }
    }

    public func hasSeenRecap(for week: Week) -> Bool { recap(for: week) != nil }

    public func recap(for week: Week) -> WeeklyRecap? {
        recaps[week.start] ?? recaps.values.sorted { $0.weekStart < $1.weekStart }.first {
            RewardWeek.matches(Week(start: $0.weekStart), week)
        }
    }
}

extension RewardsLedger: Codable {
    enum CodingKeys: String, CodingKey {
        case version, awards, recaps, purchases, grants, placements, lights, growth
    }

    private struct GrowthRecord: Codable {
        let itemID: String
        let growth: PlantGrowth
    }

    private struct LightsRecord: Codable {
        let itemID: String
        let settings: LightSettings
    }

    private struct GrantRecord: Codable {
        let key: AwardKey
        let itemID: String
    }

    /// A placement as saved before free placement (version 1): a fixed spot.
    private struct SlotPlacementRecord: Codable {
        let slotID: String
        let itemID: String
    }

    private struct PlacementRecord: Codable {
        let itemID: String
        let spot: CampSpot
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        guard version <= RewardsLedger.currentVersion else {
            throw DecodingError.dataCorruptedError(
                forKey: .version, in: c,
                debugDescription: "Saved by a newer Tippy (format \(version)); update the app first."
            )
        }
        let awards = try c.decodeIfPresent([Award].self, forKey: .awards) ?? []
        let recaps = try c.decodeIfPresent([WeeklyRecap].self, forKey: .recaps) ?? []
        // Fields added by spec 02 default to empty, so files from before it still load.
        let purchases = try c.decodeIfPresent([Purchase].self, forKey: .purchases) ?? []
        let grants = try c.decodeIfPresent([GrantRecord].self, forKey: .grants) ?? []
        // Version 1 saved fixed spots; each becomes the same point (or route).
        var placements: [String: CampSpot] = [:]
        if version < 2 {
            for record in try c.decodeIfPresent([SlotPlacementRecord].self, forKey: .placements) ?? [] {
                if let spot = CampGeometry.spot(forLegacySlot: record.slotID), placements[record.itemID] == nil {
                    placements[record.itemID] = spot
                }
            }
        } else {
            for record in try c.decodeIfPresent([PlacementRecord].self, forKey: .placements) ?? [] where placements[record.itemID] == nil {
                placements[record.itemID] = record.spot
            }
        }
        // Light settings came later; a file without them shines the standard way.
        let lights = try c.decodeIfPresent([LightsRecord].self, forKey: .lights) ?? []
        // Growing came later: a willow bought before then is already full grown.
        let growthRecords = try c.decodeIfPresent([GrowthRecord].self, forKey: .growth)
        var growth = Dictionary((growthRecords ?? []).map { ($0.itemID, $0.growth) }, uniquingKeysWith: { first, _ in first })
        if growthRecords == nil {
            let ownedBefore = Set(purchases.map(\.itemID)).union(grants.map(\.itemID))
            for itemID in CampCatalog.growing where ownedBefore.contains(itemID) { growth[itemID] = .grown }
        }
        self.init(
            awards: awards,
            recaps: recaps,
            purchases: purchases,
            grants: Dictionary(grants.map { ($0.key, $0.itemID) }, uniquingKeysWith: { first, _ in first }),
            placements: placements,
            lightSettings: Dictionary(lights.map { ($0.itemID, $0.settings) }, uniquingKeysWith: { first, _ in first }),
            growth: growth
        )
    }

    /// Dictionaries are written as arrays sorted by key, so the file is stable.
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(RewardsLedger.currentVersion, forKey: .version)
        try c.encode(awards.values.sorted { $0.key < $1.key }, forKey: .awards)
        try c.encode(recaps.values.sorted { $0.weekStart < $1.weekStart }, forKey: .recaps)
        try c.encode(purchases, forKey: .purchases)
        try c.encode(grants.map { GrantRecord(key: $0.key, itemID: $0.value) }.sorted { $0.key < $1.key }, forKey: .grants)
        try c.encode(placements.map { PlacementRecord(itemID: $0.key, spot: $0.value) }.sorted { $0.itemID < $1.itemID }, forKey: .placements)
        try c.encode(lightSettings.map { LightsRecord(itemID: $0.key, settings: $0.value) }.sorted { $0.itemID < $1.itemID }, forKey: .lights)
        try c.encode(growth.map { GrowthRecord(itemID: $0.key, growth: $0.value) }.sorted { $0.itemID < $1.itemID }, forKey: .growth)
    }
}
