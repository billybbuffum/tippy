import Foundation

/// Reads the smoke test reports from the repository's pr-media branch, as
/// raw files over HTTPS (public, no account). A plain GET of a path: no
/// cookies, no identifiers, nothing of hers. Always asks for a fresh copy,
/// since a run can replace a file at any time.
struct GitHubSmokeReportSource: SmokeReportSource {
    /// The branch's root, ending in a slash.
    let base: URL

    enum Failure: Error, LocalizedError {
        case badPath
        case notFound
        case status(Int)

        var errorDescription: String? {
            switch self {
            case .badPath: return "That isn't a smoke test file."
            case .notFound: return "That report isn't published (any more)."
            case .status(let code): return "GitHub answered with an error (\(code))."
            }
        }
    }

    func data(at path: String) async throws -> Data {
        guard !path.hasPrefix("/"), !path.contains(".."), let url = URL(string: path, relativeTo: base) else {
            throw Failure.badPath
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.httpShouldHandleCookies = false
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw http.statusCode == 404 ? Failure.notFound : Failure.status(http.statusCode)
        }
        return data
    }
}
