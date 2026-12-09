import Foundation

/// One pull request's latest run, as the index lists it: enough for a row.
public struct SmokeRunSummary: Identifiable, Hashable, Sendable, Codable {
    public let pr: Int
    public let title: String
    public let state: SmokeRunState
    public let sha: String
    public let finishedAt: Date
    public let passed: Int
    public let total: Int
    /// The names of its feature demos.
    public let demos: [String]

    public var id: Int { pr }

    public init(
        pr: Int,
        title: String,
        state: SmokeRunState,
        sha: String,
        finishedAt: Date,
        passed: Int,
        total: Int,
        demos: [String] = []
    ) {
        self.pr = pr
        self.title = title
        self.state = state
        self.sha = sha
        self.finishedAt = finishedAt
        self.passed = passed
        self.total = total
        self.demos = demos
    }

    enum CodingKeys: String, CodingKey {
        case pr, title, state, sha, finishedAt, passed, total, demos
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pr = try c.decode(Int.self, forKey: .pr)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Pull request \(pr)"
        state = try c.decodeIfPresent(SmokeRunState.self, forKey: .state) ?? .open
        sha = try c.decodeIfPresent(String.self, forKey: .sha) ?? ""
        finishedAt = try c.decode(Date.self, forKey: .finishedAt)
        passed = try c.decodeIfPresent(Int.self, forKey: .passed) ?? 0
        total = try c.decodeIfPresent(Int.self, forKey: .total) ?? 0
        demos = try c.decodeIfPresent([String].self, forKey: .demos) ?? []
    }

    public var isGreen: Bool { total > 0 && passed == total }

    public var failedCount: Int { max(total - passed, 0) }
}

/// Every published run, one per pull request (`index.json` on the pr-media
/// branch): open pull requests with their whole suite, and the most recent
/// closed ones with their feature demos kept.
public struct SmokeIndex: Hashable, Sendable, Codable {
    public let updatedAt: Date?
    /// Newest first: by when the run finished, then by pull request number.
    public let runs: [SmokeRunSummary]

    public init(updatedAt: Date? = nil, runs: [SmokeRunSummary]) {
        self.updatedAt = updatedAt
        // One row per pull request: the latest run wins.
        var latest: [Int: SmokeRunSummary] = [:]
        for run in runs {
            if let kept = latest[run.pr], kept.finishedAt >= run.finishedAt { continue }
            latest[run.pr] = run
        }
        self.runs = latest.values.sorted { a, b in
            a.finishedAt != b.finishedAt ? a.finishedAt > b.finishedAt : a.pr > b.pr
        }
    }

    enum CodingKeys: String, CodingKey {
        case updatedAt, runs
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            updatedAt: try c.decodeIfPresent(Date.self, forKey: .updatedAt),
            runs: try c.decodeIfPresent([SmokeRunSummary].self, forKey: .runs) ?? []
        )
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(updatedAt, forKey: .updatedAt)
        try c.encode(runs, forKey: .runs)
    }

    public func run(pr: Int) -> SmokeRunSummary? { runs.first { $0.pr == pr } }
}
