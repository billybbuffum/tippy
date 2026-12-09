import Foundation

/// Where a pull request stands: still open, merged, or closed unmerged.
public enum SmokeRunState: String, Hashable, Sendable, Codable {
    case open
    case merged
    case closed

    /// An unknown state from a newer workflow reads as open.
    public init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        self = SmokeRunState(rawValue: text) ?? .open
    }
}

/// How one scenario ended. Anything but `passed` counts against the run.
public enum SmokeStatus: String, Hashable, Sendable, Codable {
    case passed
    case failed
    /// It started but the recording or the test didn't finish.
    case incomplete
    /// Its shard never ran (a build or runner failure).
    case notRun = "not-run"

    /// An unknown status from a newer workflow reads as failed, never as a pass.
    public init(from decoder: Decoder) throws {
        let text = try decoder.singleValueContainer().decode(String.self)
        self = SmokeStatus(rawValue: text) ?? .failed
    }

    public var isPass: Bool { self == .passed }
}

/// One scenario in a run: its result, how long it took, the seed it started
/// from, whether the pull request showed it as a feature demo, and its
/// recording while one is kept.
public struct SmokeScenarioResult: Identifiable, Hashable, Sendable, Codable {
    /// The scenario's name, "spot-a-sighting" (its test method, kebab-cased).
    public let name: String
    public let status: SmokeStatus
    public let seconds: Int?
    public let seed: String?
    /// Shown first, as what this pull request is about.
    public let isDemo: Bool
    /// The recording's file name beside the report ("spot-a-sighting.gif"),
    /// or nil when there is none (not recorded, or dropped once the pull
    /// request closed: only feature demos are kept then).
    public let clip: String?
    public let failure: String?

    public var id: String { name }

    public init(
        name: String,
        status: SmokeStatus,
        seconds: Int? = nil,
        seed: String? = nil,
        isDemo: Bool = false,
        clip: String? = nil,
        failure: String? = nil
    ) {
        self.name = name
        self.status = status
        self.seconds = seconds
        self.seed = seed
        self.isDemo = isDemo
        self.clip = clip
        self.failure = failure
    }

    enum CodingKeys: String, CodingKey {
        case name, status, seconds, seed, isDemo = "demo", clip, failure
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        status = try c.decodeIfPresent(SmokeStatus.self, forKey: .status) ?? .failed
        seconds = try c.decodeIfPresent(Int.self, forKey: .seconds)
        seed = try c.decodeIfPresent(String.self, forKey: .seed)
        isDemo = try c.decodeIfPresent(Bool.self, forKey: .isDemo) ?? false
        clip = try c.decodeIfPresent(String.self, forKey: .clip)
        failure = try c.decodeIfPresent(String.self, forKey: .failure)
    }
}

/// The latest smoke run of one pull request, as the workflow published it
/// (`pr-<n>/report.json` on the pr-media branch).
public struct SmokeRun: Identifiable, Hashable, Sendable, Codable {
    public let pr: Int
    public let title: String
    public let state: SmokeRunState
    /// The commit the run tested.
    public let sha: String
    public let finishedAt: Date
    public let passed: Int
    public let total: Int
    /// The workflow run on GitHub, for the logs.
    public let runURL: URL?
    /// In name order, as published.
    public let scenarios: [SmokeScenarioResult]

    public var id: Int { pr }

    public init(
        pr: Int,
        title: String,
        state: SmokeRunState,
        sha: String,
        finishedAt: Date,
        passed: Int,
        total: Int,
        runURL: URL? = nil,
        scenarios: [SmokeScenarioResult]
    ) {
        self.pr = pr
        self.title = title
        self.state = state
        self.sha = sha
        self.finishedAt = finishedAt
        self.passed = passed
        self.total = total
        self.runURL = runURL
        self.scenarios = scenarios
    }

    enum CodingKeys: String, CodingKey {
        case pr, title, state, sha, finishedAt, passed, total, runURL, scenarios
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pr = try c.decode(Int.self, forKey: .pr)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Pull request \(pr)"
        state = try c.decodeIfPresent(SmokeRunState.self, forKey: .state) ?? .open
        sha = try c.decodeIfPresent(String.self, forKey: .sha) ?? ""
        finishedAt = try c.decode(Date.self, forKey: .finishedAt)
        scenarios = try c.decodeIfPresent([SmokeScenarioResult].self, forKey: .scenarios) ?? []
        passed = try c.decodeIfPresent(Int.self, forKey: .passed) ?? scenarios.filter(\.status.isPass).count
        total = try c.decodeIfPresent(Int.self, forKey: .total) ?? scenarios.count
        runURL = try c.decodeIfPresent(URL.self, forKey: .runURL)
    }

    /// Green only when every scenario ran and passed.
    public var isGreen: Bool { total > 0 && passed == total }

    public var failedCount: Int { max(total - passed, 0) }

    /// The feature demos, in the order published.
    public var demos: [SmokeScenarioResult] { scenarios.filter(\.isDemo) }

    /// The whole suite, what didn't pass first, then by name, so a failure
    /// is never below the fold.
    public var suite: [SmokeScenarioResult] {
        scenarios.sorted { a, b in
            if a.status.isPass != b.status.isPass { return !a.status.isPass }
            return a.name < b.name
        }
    }

    /// The first seven characters of the commit, as GitHub shows it.
    public var shortSHA: String { String(sha.prefix(7)) }

    /// A scenario's recording, relative to the pr-media branch's root.
    public func clipPath(for scenario: SmokeScenarioResult) -> String? {
        guard let clip = scenario.clip, SmokeReportCodec.isSafeFileName(clip) else { return nil }
        return "pr-\(pr)/\(clip)"
    }
}
