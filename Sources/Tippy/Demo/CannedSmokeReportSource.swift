import Foundation

/// For demo mode: two published smoke runs and a tiny looping clip, so the
/// Smoke tests screen has something to show without the network. #31 is
/// merged and green; #32 is open with one failure, to show how that reads.
struct CannedSmokeReportSource: SmokeReportSource {
    enum Missing: Error { case file(String) }

    func data(at path: String) async throws -> Data {
        switch path {
        case "index.json": return Data(Self.index.utf8)
        case "pr-31/report.json": return Data(Self.merged.utf8)
        case "pr-32/report.json": return Data(Self.open.utf8)
        default:
            if path.hasSuffix(".gif"), let clip = Data(base64Encoded: Self.clip) { return clip }
            throw Missing.file(path)
        }
    }

    private static let index = """
    {
      "format": 1,
      "updatedAt": "2026-11-19T17:30:00Z",
      "runs": [
        { "pr": 32, "title": "Sample: an open pull request with one failure", "state": "open", "sha": "9c1e2f40aa",
          "finishedAt": "2026-11-19T17:20:00Z", "passed": 42, "total": 43, "demos": ["gather-flowers"] },
        { "pr": 31, "title": "Sample: a merged pull request, all green", "state": "merged",
          "sha": "4dfa769381", "finishedAt": "2026-11-18T06:41:50Z", "passed": 43, "total": 43,
          "demos": ["spot-a-sighting", "wander-map"] }
      ]
    }
    """

    private static let merged = """
    {
      "format": 1, "pr": 31, "title": "Sample: a merged pull request, all green",
      "state": "merged", "sha": "4dfa769381", "finishedAt": "2026-11-18T06:41:50Z", "passed": 3, "total": 3,
      "scenarios": [
        { "name": "drink-free-today", "status": "passed", "seconds": 10, "seed": "default", "demo": false, "clip": null },
        { "name": "spot-a-sighting", "status": "passed", "seconds": 18, "seed": "wander-mid", "demo": true,
          "clip": "spot-a-sighting.gif" },
        { "name": "wander-map", "status": "passed", "seconds": 20, "seed": "wander-mid", "demo": true, "clip": "wander-map.gif" }
      ]
    }
    """

    private static let open = """
    {
      "format": 1, "pr": 32, "title": "Sample: an open pull request with one failure",
      "state": "open", "sha": "9c1e2f40aa", "finishedAt": "2026-11-19T17:20:00Z", "passed": 2, "total": 3,
      "scenarios": [
        { "name": "drink-free-today", "status": "passed", "seconds": 11, "seed": "default", "demo": false,
          "clip": "drink-free-today.gif" },
        { "name": "gather-flowers", "status": "passed", "seconds": 24, "seed": "wander-mid", "demo": true,
          "clip": "gather-flowers.gif" },
        { "name": "wander-map", "status": "failed", "seconds": 20, "seed": "wander-mid", "demo": false,
          "clip": "wander-map.gif", "failure": "wander-pet: expected Step 9, got Step 8" }
      ]
    }
    """

    /// Four frames of a pet crossing a little scene, 40 by 86 pixels.
    private static let clip = "R0lGODlhKABWAIIAAFyqsEoqSniwVPTISPr04gAAAAAAAAAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQAGQAAACwAAAAAKABWAAAI5AABCBxIsKDBgwgTKlzIsKHDhxAjLiRAsaLFixgzWkSosWPHASBBEuDosaTFkCJJmjSJcsDIgytXtnxpMCZLlDQL2tyZU6LPn0CDCh1KtKjRo0iTKl3KtKnTp1CjSp1KtarVq1izat3KtavXr2C3BhhLlqzSAALSqhUQ4OxatW2Ton3L1i3duEjnvsV7VO9avkb9wrW7l/Dfs2XLhl1It7Hjx5AjS55MubLly5gzC0io2fHDzml9agaKWahlopVRU1a9Omjpn6Mlgt7scPZbzrZz697Nu7fv38CDCx9OvLjx474DAgAh+QQBGQAFACwGACwAEAALAIJcqrBKKkp4sFT0yEj69OIAAAAAAAAAAAAIPgABCBwIoECBAAgTBiA4MICAhxAFLGQIwGHEhxMZWryYkeDGiB0bXsRIseJIiSU/QgwpUCVJii5RUjSoMGFAACH5BAEZAAUALA0ALAAQAAsAglyqsEoqSniwVPTISPr04gAAAAAAAAAAAAg+AAEIHAigQIEACBMGIDgwgICHEAUsZAjAYcSHExlavJiR4MaIHRtexEix4kiJJT9CDClQJUmKLlFSNKgwYUAAIfkEARkABQAsFAAsABAACwCCXKqwSipKeLBU9MhI+vTiAAAAAAAAAAAACD4AAQgcCKBAgQAIEwYgODCAgIcQBSxkCMBhxIcTGVq8mJHgxogdG17ESLHiSIklP0IMKVAlSYouUVI0qDBhQAA7"
}
