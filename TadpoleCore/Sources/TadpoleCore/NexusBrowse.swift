// Baldur's Gate 3-specific Nexus collection revision & Script Extender
// requirement analysis. Generic Nexus GraphQL/REST lives in NexusKit.

import Foundation
import NexusKit

/// One pinned file in a BG3 collection revision, annotated with whether it
/// needs Norbyte's Script Extender.
public struct CollectionMod: Identifiable, Hashable, Sendable {
    public let modID: Int
    public let fileID: Int
    public let modName: String
    public let fileName: String
    public let version: String?
    public let isOptional: Bool
    public let sizeKB: Int?
    public internal(set) var scriptExtender: ScriptExtenderNeed?

    public var id: Int { fileID }
}

/// Why a mod needs the Script Extender, from the requirements its author lists on Nexus.
public enum ScriptExtenderNeed: Hashable, Sendable {
    case direct
    /// Requires another mod that needs it (that mod's name).
    case through(String)
}

extension NexusRequirement {
    /// Norbyte's Script Extender: its Nexus page (mod 2172) or its GitHub.
    public var isScriptExtender: Bool {
        if modId == String(ScriptExtender.nexusModID) && externalRequirement != true { return true }
        if let url, url.localizedCaseInsensitiveContains("bg3se") { return true }
        return externalRequirement == true && (modName ?? "").localizedCaseInsensitiveContains("script extender")
    }
}

public enum ScriptExtender {
    /// "Baldur's Gate 3 Script Extender (BG3SE)" on Nexus.
    public static let nexusModID = 2172

    /// For each mod, whether it needs the Script Extender: it lists it, or
    /// it lists a mod of `requirements` that does (followed through chains).
    public static func needs(requirements: [Int: [NexusRequirement]]) -> [Int: ScriptExtenderNeed] {
        var result: [Int: ScriptExtenderNeed] = [:]
        for (modID, required) in requirements where required.contains(where: \.isScriptExtender) {
            result[modID] = .direct
        }
        var changed = true
        while changed {
            changed = false
            for (modID, required) in requirements.sorted(by: { $0.key < $1.key }) where result[modID] == nil {
                if let through = required.first(where: { $0.nexusModID.map { result[$0] != nil } ?? false }) {
                    result[modID] = .through(through.modName ?? "Mod \(through.modId ?? "")")
                    changed = true
                }
            }
        }
        return result
    }
}

public struct CollectionRevision: Sendable {
    public let collection: NexusCollection
    public let revisionNumber: Int
    public let mods: [CollectionMod]
}

public enum CollectionSort: String, CaseIterable, Sendable {
    case endorsements, downloads, updatedAt, createdAt

    var nexusSort: NexusCollectionSort {
        switch self {
        case .endorsements: .endorsements
        case .downloads: .downloads
        case .updatedAt: .updatedAt
        case .createdAt: .createdAt
        }
    }
}

private struct BG3CollectionNode: Decodable {
    struct Image: Decodable { let url: String?; let thumbnailUrl: String? }
    struct User: Decodable { let name: String? }
    struct Revision: Decodable { let revisionNumber: Int?; let modCount: Int?; let totalSize: String? }

    let slug: String
    let name: String
    let summary: String?
    let endorsements: Int?
    let totalDownloads: Int?
    let tileImage: Image?
    let user: User?
    let latestPublishedRevision: Revision?

    static let fields = """
        slug name summary endorsements totalDownloads
        tileImage { url thumbnailUrl(size: med) }
        user { name }
        latestPublishedRevision { revisionNumber modCount totalSize }
        """

    var model: NexusCollection {
        NexusCollection(
            slug: slug,
            name: name,
            summary: summary,
            author: user?.name,
            endorsements: endorsements,
            totalDownloads: totalDownloads,
            tileImageURL: (tileImage?.thumbnailUrl ?? tileImage?.url).flatMap(URL.init(string:)),
            latestRevision: latestPublishedRevision?.revisionNumber,
            modCount: latestPublishedRevision?.modCount,
            totalSize: latestPublishedRevision?.totalSize.flatMap { Int64($0) }
        )
    }
}

extension NexusClient {
    public func searchCollections(
        query: String,
        sort: CollectionSort,
        includeAdult: Bool = false,
        offset: Int = 0,
        count: Int = 30
    ) async throws -> Page<NexusCollection> {
        try await searchCollections(
            query: query,
            sort: sort.nexusSort,
            includeAdult: includeAdult,
            offset: offset,
            count: count
        )
    }

    /// A BG3 collection's pinned files with Script Extender requirement analysis.
    public func collectionRevision(slug: String, revision: Int? = nil) async throws -> CollectionRevision {
        struct Response: Decodable {
            struct Revision: Decodable {
                struct ModFile: Decodable {
                    struct File: Decodable {
                        struct Mod: Decodable {
                            struct Requirements: Decodable {
                                struct Page: Decodable { let nodes: [NexusRequirement] }
                                let nexusRequirements: Page?
                            }
                            let name: String?
                            let modId: Int
                            let modRequirements: Requirements?
                        }
                        let name: String?
                        let modId: Int?
                        let size: Int?
                        let mod: Mod?
                    }
                    let fileId: Int
                    let optional: Bool
                    let version: String?
                    let file: File?
                }
                let revisionNumber: Int
                let collection: BG3CollectionNode
                let modFiles: [ModFile]
            }
            let collectionRevision: Revision
        }
        var variables: [String: Any] = ["slug": slug, "domainName": Self.gameDomain]
        if let revision { variables["revision"] = revision }
        let response: Response = try await graphQL(
            """
            query Revision($slug: String!, $revision: Int, $domainName: String) {
              collectionRevision(slug: $slug, revision: $revision, domainName: $domainName, viewAdultContent: true) {
                revisionNumber
                collection { \(BG3CollectionNode.fields) }
                modFiles { fileId optional version file { name modId size mod { name modId modRequirements { nexusRequirements { nodes { modId modName url externalRequirement } } } } } }
              }
            }
            """,
            variables: variables
        )
        let rev = response.collectionRevision
        var mods = rev.modFiles.compactMap { entry -> CollectionMod? in
            guard let file = entry.file, let modID = file.mod?.modId ?? file.modId else { return nil }
            return CollectionMod(
                modID: modID,
                fileID: entry.fileId,
                modName: file.mod?.name ?? file.name ?? "Mod \(modID)",
                fileName: file.name ?? "",
                version: entry.version,
                isOptional: entry.optional,
                sizeKB: file.size
            )
        }
        var requirements: [Int: [NexusRequirement]] = [:]
        for entry in rev.modFiles {
            if let mod = entry.file?.mod {
                requirements[mod.modId] = mod.modRequirements?.nexusRequirements?.nodes ?? []
            }
        }
        let needs = ScriptExtender.needs(requirements: requirements)
        for index in mods.indices { mods[index].scriptExtender = needs[mods[index].modID] }
        return CollectionRevision(collection: rev.collection.model, revisionNumber: rev.revisionNumber, mods: mods)
    }
}
