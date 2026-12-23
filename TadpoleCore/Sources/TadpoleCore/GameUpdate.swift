// The game update Steam is about to install, from Steam's manifest for the
// game: a new build can turn off parts of the Script Extender.

import Foundation
import SteamKit

public struct GameUpdate: Equatable, Sendable {
    /// When Steam plans to install it (it also does when the game starts).
    /// nil: Steam hasn't planned it, or the time has passed.
    public let scheduled: Date?

    /// The update waiting for the game at `app`, or nil when it's up to date
    /// or isn't in a Steam library.
    public static func pending(for app: URL, now: Date = .now) -> GameUpdate? {
        guard let steamApp = Steam.app(containing: app), steamApp.isUpdatePending else { return nil }
        let seconds = steamApp.manifest["AppState"]?["ScheduledAutoUpdate"]?.int64 ?? 0
        let date = Date(timeIntervalSince1970: TimeInterval(seconds))
        return GameUpdate(scheduled: date > now ? date : nil)
    }
}
