import Foundation
import TippyModeration

/// The fact an award was earned for, as `"<kind>:<id>"` with days in `yyyy-MM-dd`:
/// `checkIn:2026-11-19`, `mindful:2026-11-19` (and `mindfulLonger:`,
/// `mindfulLongest:`), `pouch:<landmark>`, `find:<landmark>`. Older files also
/// hold `drinkFree:<day>` and `weekGoal:<week start>`, no longer earned (spec 12)
/// but kept, since coins are never taken back. The ledger keeps one award per key,
/// so the same fact can never pay twice. Saved files hold the raw value: never change
/// the format of an existing kind.
public struct AwardKey: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    /// A logged day (drinks or drink-free).
    public static func checkIn(_ day: LocalDate) -> AwardKey { AwardKey(rawValue: "checkIn:\(day)") }
    /// A day she took a mindful moment (spec 12).
    public static func mindful(_ day: LocalDate) -> AwardKey { AwardKey(rawValue: "mindful:\(day)") }
    /// That day's longest answer ran to a sentence or so.
    public static func mindfulLonger(_ day: LocalDate) -> AwardKey { AwardKey(rawValue: "mindfulLonger:\(day)") }
    /// ...or to a few sentences.
    public static func mindfulLongest(_ day: LocalDate) -> AwardKey { AwardKey(rawValue: "mindfulLongest:\(day)") }
    /// A drink-free day's bonus: no longer earned (spec 12), kept for older files.
    public static func drinkFree(_ day: LocalDate) -> AwardKey { AwardKey(rawValue: "drinkFree:\(day)") }
    /// A finished week within its goal, keyed by the week's start: no longer
    /// earned (spec 12), kept for older files.
    public static func weekGoal(_ week: Week) -> AwardKey { AwardKey(rawValue: "weekGoal:\(week.start)") }
    /// A coin pouch found on the Wander (granted by the app's coordinator).
    public static func pouch(_ landmarkID: String) -> AwardKey { AwardKey(rawValue: "pouch:\(landmarkID)") }
    /// A decoration found on the Wander (spec 02 records these as grants).
    public static func find(_ landmarkID: String) -> AwardKey { AwardKey(rawValue: "find:\(landmarkID)") }
    /// Coins added by hand from the hidden tester section in Settings, numbered
    /// in order. Never earned by logging; kept apart so they're easy to tell.
    public static func tester(_ number: Int) -> AwardKey { AwardKey(rawValue: "tester:\(number)") }

    /// Whether this is a tester award rather than a real one.
    public var isTester: Bool { rawValue.hasPrefix("tester:") }

    /// Whether this paid for a mindful moment, or the length of one.
    public var isMindful: Bool { rawValue.hasPrefix("mindful") }

    public var description: String { rawValue }

    public static func < (lhs: AwardKey, rhs: AwardKey) -> Bool { lhs.rawValue < rhs.rawValue }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        rawValue = try container.decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
