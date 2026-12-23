// Where BG3 keeps its mods and settings on macOS, and the game itself.

import Foundation
import SteamKit

public struct GamePaths: Sendable {
    /// ~/Documents/Larian Studios/Baldur's Gate 3
    public var documents: URL

    /// TADPOLE_BG3_DOCUMENTS points the app at another folder (for testing
    /// without touching the real one).
    public init(home: URL = .homeDirectory) {
        if let override = ProcessInfo.processInfo.environment["TADPOLE_BG3_DOCUMENTS"], !override.isEmpty {
            documents = URL(filePath: override, directoryHint: .isDirectory)
        } else {
            documents = home.appending(path: "Documents/Larian Studios/Baldur's Gate 3", directoryHint: .isDirectory)
        }
    }

    public init(documents: URL) {
        self.documents = documents
    }

    public var modsFolder: URL { documents.appending(path: "Mods", directoryHint: .isDirectory) }
    public var modSettings: URL { documents.appending(path: "PlayerProfiles/Public/modsettings.lsx") }
    public var saves: URL { documents.appending(path: "PlayerProfiles/Public/Savegames/Story", directoryHint: .isDirectory) }
    /// Next to the game's folder, so they survive reinstalling the game.
    public var saveBackups: URL {
        documents.deletingLastPathComponent().appending(path: "Tadpole Save Backups", directoryHint: .isDirectory)
    }

    /// The folder exists once the game has been run.
    public var gameHasRun: Bool {
        FileManager.default.fileExists(atPath: modSettings.path(percentEncoded: false))
    }

    public static let steamAppID = "1086940"
    /// The Mac game's bundle id (Steam build 4.1.1, Patch 8).
    public static let bundleIdentifier = "com.larian.bg3"

    /// The game's page in Steam's library, where its update can be started.
    public static var steamPage: URL { SteamLink.libraryPage(appID: steamAppID) }

    /// A value from an app's Info.plist, read from the disk each time: Bundle
    /// keeps what it read first, so a game updated while Tadpole is open
    /// would keep its old version.
    public static func infoValue(_ key: String, of app: URL) -> String? {
        guard let data = try? Data(contentsOf: app.appending(path: "Contents/Info.plist")),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        return info[key] as? String
    }
}
