import Foundation
import Observation
import TippyModeration
import TippyRewards

/// The Rewards context's model: the coin ledger and weekly recaps, and the one
/// place they change and are saved. It follows the journal through
/// `JournalModel.onJournalChange` (wired in the composition root), recording
/// whatever awards the journal newly earns. Rules live in TippyRewards.
@MainActor
@Observable
final class RewardsModel {
    private(set) var ledger: RewardsLedger
    /// Something to tell the user (an unreadable file, a failed save).
    var message: String?
    /// Coins from syncs that recorded something new, not yet shown. Home shows the
    /// "+N coins" toast, then calls `acknowledgeEarned()`.
    private(set) var lastEarned: Int?
    /// The finished week whose recap is due, refreshed on every sync.
    private(set) var pendingRecap: Week?

    private let store: any RewardsStore
    private let rules: EarningRules
    private let clock: Now

    init(store: any RewardsStore, clock: @escaping Now, rules: EarningRules = .standard) {
        self.store = store
        self.clock = clock
        self.rules = rules
        var loaded = RewardsLedger()
        var problem: String?
        do {
            loaded = try store.load() ?? RewardsLedger()
        } catch {
            problem = "Tippy couldn't read its saved coins, so they started fresh. The unreadable file was kept aside."
        }
        self.ledger = loaded
        self.message = problem
    }

    // MARK: Derived state

    var balance: Int { ledger.balance }

    func coinsEarned(in week: Week) -> Int { ledger.coinsEarned(in: week) }

    /// What her mindful moments earned in `week` (spec 12).
    func mindfulCoins(in week: Week) -> Int { ledger.mindfulCoins(in: week) }

    func hasSeenRecap(for week: Week) -> Bool { ledger.hasSeenRecap(for: week) }

    /// What she wrote at the end of `week` to try the week after.
    func nextWeekIdea(for week: Week) -> String? { ledger.recap(for: week)?.nextWeekIdea }

    // MARK: Commands

    /// Records every award the journal newly qualifies for and works out the due recap.
    func sync(journal: Journal, today: LocalDate) {
        let new = AwardPolicy.eligibleAwards(journal: journal, today: today, rules: rules)
            .filter { !ledger.hasAward($0.key) }
        if !new.isEmpty, mutate({ ledger in for award in new { ledger.record(award) } }) {
            noteEarned(new.reduce(0) { $0 + $1.coins })
        }
        pendingRecap = RecapPolicy.weekToRecap(journal: journal, ledger: ledger, today: today)
    }

    /// Awards coins for a fact outside the journal (a pouch found on the Wander).
    /// Idempotent by key. True when the award was new.
    @discardableResult
    func award(coins: Int, key: AwardKey, on day: LocalDate) -> Bool {
        guard let award = Award(key: key, coins: coins, earnedOn: day), !ledger.hasAward(key) else { return false }
        guard mutate({ _ = $0.record(award) }) else { return false }
        noteEarned(coins)
        return true
    }

    /// Grants a decoration found on the Wander, once per key. True if it was new.
    @discardableResult
    func grant(itemID: String, key: AwardKey) -> Bool {
        var granted = false
        mutate { granted = $0.grant(itemID, key: key) }
        return granted
    }

    // MARK: Camp

    func owns(_ itemID: String) -> Bool { ledger.owns(itemID) }

    func canAfford(_ item: CatalogItem) -> Bool { ledger.balance >= item.price }

    /// What's out in the camp and where, for the scene.
    var placed: [(item: CatalogItem, spot: CampSpot)] {
        ledger.placements.compactMap { id, spot in CampCatalog.item(id).map { (item: $0, spot: spot) } }
            .sorted { $0.item.id < $1.item.id }
    }

    func spot(of itemID: String) -> CampSpot? { ledger.spot(of: itemID) }

    /// The strand hanging on a route, if any.
    func item(onRoute routeID: String) -> CatalogItem? { ledger.item(onRoute: routeID).flatMap(CampCatalog.item) }

    /// Whether twelve are out already (spec 09).
    var campIsFull: Bool { ledger.placements.count >= CampGeometry.maxOut }

    /// Owned items not placed anywhere, optionally only those that fit `kind`.
    func storedItems(fitting kind: SlotKind? = nil) -> [CatalogItem] {
        ledger.storedItems().compactMap(CampCatalog.item).filter { kind == nil || $0.kind == kind }
    }

    /// Buys an item. A repeat tap on something already bought is ignored
    /// quietly rather than reported. True when the purchase was recorded.
    @discardableResult
    func buy(_ itemID: String) -> Bool {
        guard !ledger.owns(itemID) else { return false }
        let now = clock()
        return mutate { try $0.buy(itemID, at: now) }
    }

    /// Places (or moves) an item; a point is nudged to where its kind may go.
    @discardableResult
    func place(_ itemID: String, at spot: CampSpot) -> Bool {
        mutate { _ = try $0.place(itemID, at: spot) }
    }

    /// Places an item at a free, familiar spot for its kind, for "Place it now".
    @discardableResult
    func placeSuggested(_ itemID: String) -> Bool {
        mutate { _ = try $0.placeSuggested(itemID) }
    }

    /// Coins added by hand from the hidden tester section, so far.
    var testerCoins: Int { ledger.testerCoins }

    /// Adds coins for testing (the hidden tester section in Settings).
    func addTesterCoins(_ coins: Int, on day: LocalDate) {
        var added: Award?
        mutate { added = $0.addTesterCoins(coins, on: day) }
        if let added { noteEarned(added.coins) }
    }

    /// Grown willows arched together (spec 10).
    var willowArches: [WillowArch] { ledger.willowArches }

    /// Willows reaching for each other, and which way each leans (spec 10).
    var willowLeans: [String: WillowLean] { ledger.willowLeans }

    /// For a shop card selling copies (the willows): the next one to buy, or
    /// nil once she has them all; for any other item, itself if not owned.
    func nextToBuy(inGroupOf item: CatalogItem) -> CatalogItem? {
        CampCatalog.group(of: item.id).first { !ledger.owns($0) }.flatMap(CampCatalog.item)
    }

    /// How many of a card's copies she has.
    func ownedCount(inGroupOf item: CatalogItem) -> Int {
        CampCatalog.group(of: item.id).filter { ledger.owns($0) }.count
    }

    /// How far a growing decoration has come.
    func growth(of itemID: String) -> PlantGrowth { ledger.growth(of: itemID) }

    /// Waters a growing decoration (once a day). Returns its stage before and
    /// after, so the caller can celebrate a new stage; nil if it was refused.
    @discardableResult
    func water(_ itemID: String, on day: LocalDate) -> (before: GrowthStage, after: GrowthStage)? {
        let before = ledger.growth(of: itemID).stage
        var after = before
        guard mutate({ after = try $0.water(itemID, on: day) }) else { return nil }
        return (before, after)
    }

    /// How a strand of lights shines.
    func lights(for itemID: String) -> LightSettings { ledger.lights(for: itemID) }

    /// Changes how a strand of lights shines (saved straight away).
    @discardableResult
    func setLights(_ settings: LightSettings, for itemID: String) -> Bool {
        mutate { try $0.setLights(settings, for: itemID) }
    }

    /// Puts a placed item away, into storage.
    func store(_ itemID: String) {
        mutate { $0.store(itemID) }
    }

    /// The recap was seen; `nextWeekIdea` is her optional idea for the week after.
    func markRecapSeen(_ week: Week, nextWeekIdea: String?) {
        let now = clock()
        mutate { $0.markRecapSeen(week, at: now, nextWeekIdea: nextWeekIdea) }
        if pendingRecap == week { pendingRecap = nil }
    }

    /// The toast for `lastEarned` has been shown.
    func acknowledgeEarned() {
        lastEarned = nil
    }

    // MARK: Restore

    /// Replaces the ledger wholesale (a restore). Saves first and throws if that
    /// fails. Nothing restored is news, so no toast.
    func replace(with ledger: RewardsLedger) throws {
        try store.save(ledger)
        self.ledger = ledger
        lastEarned = nil
        pendingRecap = nil
    }

    // MARK: Plumbing

    private func noteEarned(_ coins: Int) {
        lastEarned = (lastEarned ?? 0) + coins
    }

    /// The single path for every change: apply it to a copy through the aggregate,
    /// commit it, and save only if something changed. Returns false (with `message`
    /// set) when the change was refused.
    @discardableResult
    private func mutate(_ change: (inout RewardsLedger) throws -> Void) -> Bool {
        var copy = ledger
        do {
            try change(&copy)
        } catch let problem as RewardsLedger.Problem {
            message = problem.message
            return false
        } catch {
            message = error.localizedDescription
            return false
        }
        guard copy != ledger else { return true }
        ledger = copy
        do {
            try store.save(copy)
        } catch {
            message = "Couldn't save your coins: \(error.localizedDescription)"
        }
        return true
    }
}

extension RewardsLedger.Problem {
    var message: String {
        switch self {
        case .unknownItem: return "That decoration isn't in the catalog."
        case .notForSale: return "That one can't be bought; it's found on the Wander."
        case .alreadyOwned: return "You already have that one."
        case .insufficientCoins: return "Not enough coins for that yet. Every check-in earns more."
        case .notOwned: return "Buy or find that decoration first."
        case .unknownSlot: return "That spot isn't in the camp."
        case .wrongSlotKind: return "That decoration doesn't fit there."
        case .campFull: return "Twelve decorations are out already. Put one away to make room."
        case .notLights: return "Only string lights have light settings."
        case .doesNotGrow: return "That decoration doesn't need water."
        case .notPlaced: return "Put it out in the camp to water it."
        case .alreadyWatered: return "It's had its water for today."
        case .fullyGrown: return "It's fully grown."
        }
    }
}
