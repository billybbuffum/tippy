import Foundation

/// How many coins each fact earns (spec 01, as changed by spec 12). Coins pay
/// for honest logging and for noticing, never for how much or how little she
/// drank: no drink-free or goal bonus, so a drink never costs her coins.
public struct EarningRules: Hashable, Sendable {
    /// Per logged day, with drinks or drink-free.
    public var checkIn: Int
    /// A day she took a mindful moment: reflected, or said what she enjoyed about a drink.
    public var mindfulMoment: Int
    /// On top, when that day's longest answer runs to `longerAnswerLength` characters...
    public var longerAnswer: Int
    public var longerAnswerLength: Int
    /// ...and on top of that again at `longestAnswerLength`.
    public var longestAnswer: Int
    public var longestAnswerLength: Int
    /// The back-fill window: a day earns only if `day >= today - backfillDays`.
    public var backfillDays: Int

    public init(
        checkIn: Int = 5,
        mindfulMoment: Int = 3,
        longerAnswer: Int = 2,
        longerAnswerLength: Int = 40,
        longestAnswer: Int = 3,
        longestAnswerLength: Int = 120,
        backfillDays: Int = 7
    ) {
        self.checkIn = checkIn
        self.mindfulMoment = mindfulMoment
        self.longerAnswer = longerAnswer
        self.longerAnswerLength = longerAnswerLength
        self.longestAnswer = longestAnswer
        self.longestAnswerLength = longestAnswerLength
        self.backfillDays = backfillDays
    }

    public static let standard = EarningRules()
}
