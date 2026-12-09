import Foundation
import TippyModeration

// Application-layer ports: what the app needs from the platform, stated in
// domain terms. Adapters in Sources/Tippy/Adapters implement them with Apple
// frameworks; Sources/Tippy/Demo has stand-ins for the UI smoke test. The
// journal's own port, `JournalStore`, is a repository and lives with its
// aggregate in TippyModeration.

/// Port for the evening check-in reminder.
protocol ReminderScheduling {
    func requestAuthorization() async -> Bool
    /// Replaces every pending reminder with one per day in `days`.
    func schedule(days: [LocalDate], hour: Int, minute: Int, petName: String, calendar: Calendar)
    func cancelAll()
}

/// The current instant. Injected so the app (and demo mode) control "now".
typealias Now = () -> Date

/// Port for the published UI smoke test reports (spec 14): the bytes of a
/// file on the pr-media branch, by its path there (`index.json`,
/// `pr-31/report.json`, `pr-31/spot-a-sighting.gif`). Read-only, and only
/// when the Smoke tests screen asks: nothing of hers is ever sent.
protocol SmokeReportSource: Sendable {
    func data(at path: String) async throws -> Data
}
