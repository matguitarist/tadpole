// The downloads list, kept between launches: what was installed, what failed, and what was still going when
// Tadpole quit.

import Foundation

public struct DownloadHistory: Codable, Equatable, Sendable {
    public enum Outcome: Codable, Equatable, Sendable {
        case installed([String])
        case failed(String)
        case cancelled
        /// Still waiting, downloading or installing when Tadpole quit.
        case interrupted
    }

    public struct Entry: Codable, Equatable, Sendable {
        public var title: String
        public var outcome: Outcome
        public var date: Date

        public init(title: String, outcome: Outcome, date: Date = .now) {
            self.title = title
            self.outcome = outcome
            self.date = date
        }
    }

    /// Newest first, as the list shows them.
    public var entries: [Entry]

    /// The most kept: older ones drop off.
    public static let limit = 100

    public init(entries: [Entry] = []) {
        self.entries = Array(entries.prefix(Self.limit))
    }

    /// An empty history when the file is missing or unreadable.
    public static func load(from url: URL) -> DownloadHistory {
        guard let data = try? Data(contentsOf: url),
              let history = try? JSONDecoder().decode(DownloadHistory.self, from: data) else { return DownloadHistory() }
        return history
    }

    public func save(to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(DownloadHistory(entries: entries)).write(to: url, options: .atomic)
    }
}
