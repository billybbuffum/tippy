import Foundation
import Observation
import TippySmokeReports

/// The Smoke tests screen's model (spec 14): the published UI smoke test
/// runs, read from the pr-media branch through `SmokeReportSource` only when
/// the screen asks. Nothing is saved, and nothing of hers is sent: it is the
/// one place the app reads from the network, and it only reads. Decoding and
/// every rule about what a run shows live in TippySmokeReports.
@MainActor
@Observable
final class SmokeReportsModel {
    /// The latest index, once loaded.
    private(set) var index: SmokeIndex?
    private(set) var isLoadingIndex = false
    /// Why the index couldn't be loaded, in her words.
    private(set) var indexProblem: String?
    /// Runs loaded so far, by pull request.
    private(set) var runs: [Int: SmokeRun] = [:]
    /// Why a run couldn't be loaded.
    private(set) var runProblems: [Int: String] = [:]

    private let source: any SmokeReportSource

    init(source: any SmokeReportSource) {
        self.source = source
    }

    /// Fetches the index again. Keeps the last good one if this fails.
    func refresh() async {
        guard !isLoadingIndex else { return }
        isLoadingIndex = true
        defer { isLoadingIndex = false }
        do {
            let data = try await source.data(at: SmokeReportCodec.indexPath)
            index = try SmokeReportCodec.decodeIndex(data)
            indexProblem = nil
        } catch {
            indexProblem = SmokeReportsModel.describe(error)
        }
    }

    /// Fetches one pull request's run (again, so a newer run shows).
    func loadRun(_ pr: Int) async {
        do {
            let data = try await source.data(at: SmokeReportCodec.reportPath(pr: pr))
            runs[pr] = try SmokeReportCodec.decodeRun(data)
            runProblems[pr] = nil
        } catch {
            runProblems[pr] = SmokeReportsModel.describe(error)
        }
    }

    /// A scenario's recording (a GIF), or nil when there is none or it
    /// couldn't be fetched.
    func clip(_ scenario: SmokeScenarioResult, of run: SmokeRun) async -> Data? {
        guard let path = run.clipPath(for: scenario) else { return nil }
        return try? await source.data(at: path)
    }

    private static func describe(_ error: Error) -> String {
        switch error {
        case SmokeReportCodec.Problem.newerFormat(_):
            return "These reports are from a newer Tippy. Update the app to read them."
        case SmokeReportCodec.Problem.unreadable:
            return "The report couldn't be read."
        case let error as URLError where error.code == .notConnectedToInternet || error.code == .networkConnectionLost:
            return "No connection. Smoke tests are read from GitHub, so try again once you're online."
        default:
            return "Couldn't load the smoke tests: \(error.localizedDescription)"
        }
    }
}
