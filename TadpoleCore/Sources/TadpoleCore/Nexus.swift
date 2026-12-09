// Baldur's Gate 3 extensions on NexusKit, plus Tadpole's download helper and
// cross-app nxm:// routing.

import DownloadKit
import Foundation
@_exported import NexusKit

extension NXMLink {
    public var isForBG3: Bool { matches(.baldursGate3) }
}

extension NexusMod {
    public var pageURL: URL { pageURL(for: .baldursGate3) }
}

extension NexusCollection {
    public var pageURL: URL { pageURL(for: .baldursGate3) }

    public init(slug: String) {
        self.init(slug: slug, name: slug)
    }
}

extension NexusClient {
    public typealias EndorsementStatus = NexusEndorsementStatus
    public typealias Page<Item: Sendable> = NexusPage<Item>

    public static let gameDomain = NexusGame.baldursGate3.domain
    public static let gameID = NexusGame.baldursGate3.id
    public static let homeURL = NexusGame.baldursGate3.homeURL

    public static func modPageURL(_ modID: Int) -> URL {
        NexusGame.baldursGate3.modPageURL(modID)
    }

    public static func modID(fromLinkOrNumber text: String) -> Int? {
        NexusGame.baldursGate3.modID(fromLinkOrNumber: text)
    }

    public static func modManagerDownloadPageURL(modID: Int, fileID: Int) -> URL {
        NexusGame.baldursGate3.modManagerDownloadPageURL(modID: modID, fileID: fileID)
    }

    public init(apiKey: String?, appVersion: String, session: URLSession = .shared) {
        self.init(
            game: .baldursGate3,
            apiKey: apiKey,
            applicationName: "Tadpole",
            applicationVersion: appVersion,
            session: session
        )
    }

    public func trackedMods() async throws -> Set<Int> {
        try await trackedModIDs()
    }

    public func files(forMod modID: Int) async throws -> [NexusFile] {
        try await modFiles(modID: modID)
    }

    public func requirements(forMod modID: Int) async throws -> [NexusRequirement] {
        try await modRequirements(modID: modID)
    }

    static func modsFilter(query: String, includeAdult: Bool) -> [String: Any] {
        modsFilter(gameDomain: gameDomain, query: query, includeAdult: includeAdult)
    }

    static func collectionsFilter(query: String, includeAdult: Bool) -> [String: Any] {
        collectionsFilter(gameDomain: gameDomain, query: query, includeAdult: includeAdult)
    }
}

/// Downloads a file with progress through DownloadKit (retried from where it
/// stopped when the connection drops, checked against `sha256` when given),
/// with the server's failures in Nexus's words. It sends the system's own
/// User-Agent, as Tadpole's downloads always did.
public enum FileDownloader {
    static let options = DownloadOptions(usesSystemUserAgent: true, prefersSuggestedFilename: true)

    public static func download(_ url: URL, sha256: String? = nil,
                                progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let folder = try Download.temporaryFolder(prefix: "tadpole-download")
        do {
            return try await Download.file(url, into: folder, sha256: sha256, options: options) { step in
                if let fraction = step.fraction { progress(fraction) }
            }
        } catch {
            try? FileManager.default.removeItem(at: folder)
            switch error as? DownloadError {
            case .http(let status, _): throw NexusError.failed(status: status, serverMessage: nil)
            case .rateLimited: throw NexusError.rateLimited
            case .badResponse, .rangesNotSupported: throw NexusError.failed(status: 0, serverMessage: nil)
            case .checksumMismatch, .invalidChecksum, nil: throw error
            }
        }
    }
}

/// nxm:// links from the browser ("Mod Manager Download"): Tadpole handles
/// Baldur's Gate 3's, and passes Stardew Valley's to Starseed (which passes
/// Baldur's Gate 3's back), so either app can be the browser's handler.
public enum NXMRouting: Equatable, Sendable {
    case handle
    /// For another mod manager (its bundle identifier).
    case forward(bundleIdentifier: String, appName: String)
    case unsupported(gameDomain: String)

    /// The other apps, by Nexus game domain.
    public static let otherApps: [String: (bundleIdentifier: String, name: String)] = [
        "stardewvalley": ("local.stardew-mod-manager", "Starseed"),
    ]

    public static func route(_ url: URL) -> NXMRouting? {
        guard url.scheme?.lowercased() == "nxm", let domain = url.host?.lowercased(), !domain.isEmpty else { return nil }
        if domain == NexusClient.gameDomain { return .handle }
        if let app = otherApps[domain] { return .forward(bundleIdentifier: app.bundleIdentifier, appName: app.name) }
        return .unsupported(gameDomain: domain)
    }
}
