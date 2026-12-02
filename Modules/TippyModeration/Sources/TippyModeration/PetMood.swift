import Foundation

/// How the pet feels (spec 11). Drinks never lower it: the pet doesn't sulk,
/// worry or go to bed because she had a drink, however many. It's happy to see
/// her, thrives when she pauses for a mindful moment, and "waiting" only means
/// today hasn't been logged yet, after her reminder time.
public enum PetMood: String, Sendable, CaseIterable {
    case thriving
    case happy
    case waiting
}

/// Derives the pet's mood from today. A domain service: pure, no clock, no
/// storage, and nothing about how much she drank.
public enum MoodPolicy {
    /// - `mindfulToday`: she reflected on today, or said what she enjoyed about
    ///   a drink (spec 11).
    public static func mood(
        checkedInToday: Bool,
        mindfulToday: Bool,
        reminderTimePassed: Bool = false
    ) -> PetMood {
        if mindfulToday { return .thriving }
        if !checkedInToday && reminderTimePassed { return .waiting }
        return .happy
    }
}
