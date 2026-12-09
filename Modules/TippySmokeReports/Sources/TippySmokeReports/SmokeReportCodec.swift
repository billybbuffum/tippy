import Foundation

/// The published format (`format` 1): JSON with ISO 8601 instants, written by
/// `scripts/ui-smoke-report.py` and `scripts/ui-smoke-publish.sh`. Where each
/// file sits on the pr-media branch is decided here too, so the app and the
/// workflow agree in one place (the scripts follow it).
public enum SmokeReportCodec {
    public static let currentFormat = 1

    /// The index of runs, at the branch's root.
    public static let indexPath = "index.json"

    /// One pull request's run.
    public static func reportPath(pr: Int) -> String { "pr-\(pr)/report.json" }

    public enum Problem: Error, Equatable, Sendable {
        /// Published by a newer workflow than this app understands.
        case newerFormat(Int)
        /// Not a report at all.
        case unreadable
    }

    public static func decodeIndex(_ data: Data) throws -> SmokeIndex {
        try decode(SmokeIndex.self, from: data)
    }

    public static func decodeRun(_ data: Data) throws -> SmokeRun {
        try decode(SmokeRun.self, from: data)
    }

    public static func encode<Value: Encodable>(_ value: Value) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(Formatted(value: value))
    }

    /// A clip's file name: a plain name, never a path, so a report can only
    /// point at a file beside it.
    public static func isSafeFileName(_ name: String) -> Bool {
        guard !name.isEmpty, !name.hasPrefix("."), name.count <= 200 else { return false }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_."))
        return name.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    private struct Header: Decodable {
        let format: Int?
    }

    private struct Formatted<Value: Encodable>: Encodable {
        let value: Value

        func encode(to encoder: Encoder) throws {
            try value.encode(to: encoder)
            var c = encoder.container(keyedBy: Key.self)
            try c.encode(SmokeReportCodec.currentFormat, forKey: .format)
        }

        enum Key: String, CodingKey { case format }
    }

    private static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> Value {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let header: Header
        do {
            header = try decoder.decode(Header.self, from: data)
        } catch {
            throw Problem.unreadable
        }
        if let format = header.format, format > currentFormat { throw Problem.newerFormat(format) }
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw Problem.unreadable
        }
    }
}
