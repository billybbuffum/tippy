import XCTest
@testable import TippySmokeReports

/// The smoke test reports the app reads (spec 14): the published format,
/// what a run shows first, and the index's order.
final class SmokeReportTests: XCTestCase {
    let report = """
    {
      "format": 1,
      "pr": 31,
      "title": "Let her spot creatures hiding beside the Wander's quiet steps",
      "state": "merged",
      "sha": "4dfa769381a84549c64ed10f6766aa79b6b9cb65",
      "finishedAt": "2026-12-04T06:41:50Z",
      "runURL": "https://github.com/billybbuffum/tippy/actions/runs/47280781479",
      "passed": 2,
      "total": 3,
      "scenarios": [
        { "name": "fork-explore", "status": "passed", "seconds": 71, "seed": "at-fork", "demo": true, "clip": "fork-explore.gif" },
        { "name": "spot-a-sighting", "status": "passed", "seconds": 18, "seed": "wander-mid", "demo": true, "clip": "spot-a-sighting.gif" },
        { "name": "wander-map", "status": "failed", "seconds": 20, "seed": "wander-mid", "demo": false, "clip": null,
          "failure": "XCTAssertEqual failed" }
      ]
    }
    """

    func testDecodesARun() throws {
        let run = try SmokeReportCodec.decodeRun(Data(report.utf8))
        XCTAssertEqual(run.pr, 31)
        XCTAssertEqual(run.state, .merged)
        XCTAssertEqual(run.shortSHA, "4dfa769")
        XCTAssertEqual(run.finishedAt, Date(timeIntervalSince1970: 1_796_366_510))
        XCTAssertEqual(run.runURL?.host, "github.com")
        XCTAssertFalse(run.isGreen)
        XCTAssertEqual(run.failedCount, 1)
        XCTAssertEqual(run.demos.map(\.name), ["fork-explore", "spot-a-sighting"])
        XCTAssertEqual(run.suite.map(\.name), ["wander-map", "fork-explore", "spot-a-sighting"], "failures first")
        XCTAssertEqual(run.scenarios[2].failure, "XCTAssertEqual failed")
    }

    func testClipPathsStayBesideTheReport() throws {
        let run = try SmokeReportCodec.decodeRun(Data(report.utf8))
        XCTAssertEqual(run.clipPath(for: run.scenarios[1]), "pr-31/spot-a-sighting.gif")
        XCTAssertNil(run.clipPath(for: run.scenarios[2]), "no clip once it's dropped")
        for bad in ["../index.json", "a/b.gif", ".hidden.gif", "", "x y.gif"] {
            let scenario = SmokeScenarioResult(name: "x", status: .passed, clip: bad)
            XCTAssertNil(run.clipPath(for: scenario), bad)
        }
        XCTAssertEqual(SmokeReportCodec.reportPath(pr: 31), "pr-31/report.json")
        XCTAssertEqual(SmokeReportCodec.indexPath, "index.json")
    }

    func testUnknownValuesNeverReadAsAPass() throws {
        let json = """
        { "pr": 7, "finishedAt": "2026-12-01T10:00:00Z",
          "state": "queued",
          "scenarios": [ { "name": "a", "status": "exploded" }, { "name": "b", "status": "passed" }, { "name": "c" } ] }
        """
        let run = try SmokeReportCodec.decodeRun(Data(json.utf8))
        XCTAssertEqual(run.state, .open)
        XCTAssertEqual(run.scenarios.map(\.status), [.failed, .passed, .failed])
        XCTAssertEqual(run.passed, 1, "counted from the scenarios when missing")
        XCTAssertEqual(run.total, 3)
        XCTAssertEqual(run.title, "Pull request 7")
        XCTAssertFalse(run.scenarios[0].isDemo)
        XCTAssertEqual(SmokeStatus(rawValue: "not-run"), .notRun)
    }

    func testRefusesANewerFormatAndGarbage() {
        let newer = #"{ "format": 2, "runs": [] }"#
        XCTAssertThrowsError(try SmokeReportCodec.decodeIndex(Data(newer.utf8))) { error in
            XCTAssertEqual(error as? SmokeReportCodec.Problem, .newerFormat(2))
        }
        XCTAssertThrowsError(try SmokeReportCodec.decodeRun(Data("<html>404</html>".utf8))) { error in
            XCTAssertEqual(error as? SmokeReportCodec.Problem, .unreadable)
        }
        XCTAssertThrowsError(try SmokeReportCodec.decodeRun(Data(#"{ "format": 1, "pr": 3 }"#.utf8))) { error in
            XCTAssertEqual(error as? SmokeReportCodec.Problem, .unreadable, "a run needs its finish time")
        }
    }

    func testIndexListsNewestFirstOncePerPullRequest() throws {
        let json = """
        {
          "format": 1,
          "updatedAt": "2026-12-04T06:42:00Z",
          "runs": [
            { "pr": 29, "title": "Older", "state": "merged", "sha": "a", "finishedAt": "2026-12-02T10:00:00Z", "passed": 41, "total": 41 },
            { "pr": 31, "title": "Newest", "state": "open", "sha": "b", "finishedAt": "2026-12-04T06:41:50Z", "passed": 42, "total": 43,
              "demos": ["spot-a-sighting"] },
            { "pr": 30, "title": "Same time", "state": "merged", "sha": "c", "finishedAt": "2026-12-02T10:00:00Z", "passed": 42, "total": 42 },
            { "pr": 31, "title": "Stale", "state": "open", "sha": "d", "finishedAt": "2026-12-03T06:00:00Z", "passed": 43, "total": 43 }
          ]
        }
        """
        let index = try SmokeReportCodec.decodeIndex(Data(json.utf8))
        XCTAssertEqual(index.runs.map(\.pr), [31, 30, 29])
        XCTAssertEqual(index.run(pr: 31)?.title, "Newest", "the latest run of a pull request wins")
        XCTAssertEqual(index.run(pr: 31)?.failedCount, 1)
        XCTAssertFalse(index.run(pr: 31)?.isGreen ?? true)
        XCTAssertEqual(index.run(pr: 31)?.demos, ["spot-a-sighting"])
        XCTAssertTrue(index.run(pr: 29)?.isGreen ?? false)
        XCTAssertNotNil(index.updatedAt)
    }

    func testAnEmptyIndexHasNoRuns() throws {
        let index = try SmokeReportCodec.decodeIndex(Data(#"{ "format": 1 }"#.utf8))
        XCTAssertEqual(index.runs, [])
        XCTAssertFalse(SmokeRunSummary(pr: 1, title: "", state: .open, sha: "", finishedAt: .distantPast, passed: 0, total: 0).isGreen,
                       "nothing ran is not green")
    }

    func testRoundTrip() throws {
        let run = try SmokeReportCodec.decodeRun(Data(report.utf8))
        let data = try SmokeReportCodec.encode(run)
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"format\" : 1"))
        XCTAssertTrue(String(decoding: data, as: UTF8.self).contains("\"demo\" : true"))
        XCTAssertEqual(try SmokeReportCodec.decodeRun(data), run)
        let index = SmokeIndex(runs: [
            SmokeRunSummary(pr: 31, title: run.title, state: .merged, sha: run.sha, finishedAt: run.finishedAt,
                            passed: 2, total: 3, demos: ["spot-a-sighting"]),
        ])
        XCTAssertEqual(try SmokeReportCodec.decodeIndex(SmokeReportCodec.encode(index)), index)
    }
}
