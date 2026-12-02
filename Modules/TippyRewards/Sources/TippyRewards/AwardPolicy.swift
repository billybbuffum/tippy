import Foundation
import TippyModeration

/// Which awards the journal earns. A domain service: pure, so syncing the same
/// journal twice gives the same list, and the ledger ignores keys it already has.
public enum AwardPolicy {
    /// Every award the journal currently qualifies for, for days in the
    /// back-fill window (`today - 7 ... today`):
    /// - `checkIn(d)` for each logged day `d`, with drinks or drink-free;
    /// - `mindful(d)` for each day she took a mindful moment (spec 11), and on
    ///   top `mindfulLonger(d)` and `mindfulLongest(d)` when that day's longest
    ///   answer is long enough. At most one of each a day, however many drinks
    ///   she wrote about, so more drinks never mean more coins.
    /// Nothing depends on how much she drank (spec 12).
    public static func eligibleAwards(journal: Journal, today: LocalDate, rules: EarningRules = .standard) -> [Award] {
        var awards: [Award] = []
        let earliest = today.adding(days: -rules.backfillDays)
        var day = earliest
        while day <= today {
            if journal.isCheckedIn(day), let award = Award(key: .checkIn(day), coins: rules.checkIn, earnedOn: day) {
                awards.append(award)
            }
            if journal.tookMindfulMoment(on: day) {
                let longest = journal.mindfulAnswers(on: day).map(\.count).max() ?? 0
                let tiers: [(AwardKey, Int, Bool)] = [
                    (.mindful(day), rules.mindfulMoment, true),
                    (.mindfulLonger(day), rules.longerAnswer, longest >= rules.longerAnswerLength),
                    (.mindfulLongest(day), rules.longestAnswer, longest >= rules.longestAnswerLength),
                ]
                for (key, coins, earned) in tiers where earned {
                    if let award = Award(key: key, coins: coins, earnedOn: day) { awards.append(award) }
                }
            }
            day = day.adding(days: 1)
        }
        return awards
    }
}
