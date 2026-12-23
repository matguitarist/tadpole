// User preferences (UserDefaults keys), the app's theme, and
// the About panel's credits.

import AppKit
import AppShellDesign
import SwiftUI

enum Preferences {
    static let theme = "theme"
    static let closeBrowserAfterDownload = "closeBrowserAfterDownload"
    static let settingsTab = "settingsTab"
    static let checkModUpdates = "checkModUpdates"
    static let notifyModUpdates = "notifyModUpdates"
    static let skipScriptExtenderMods = "skipScriptExtenderMods"
    static let showMenuBarIcon = "showMenuBarIcon"  // default on
    static let reportAfterPlaying = "reportAfterPlaying"  // default on
    static let backupBeforePlay = "backupBeforePlay"  // default on
    static let showModPictures = "showModPictures"  // default on
    static let showAdultContent = "showAdultContent"  // default off: Nexus mods and collections marked adult
    static let scriptExtenderSource = "scriptExtenderSource"  // whose bg3se-macos (ScriptExtenderSource), default the original
    static let setupCompleted = "setupCompleted"  // the setup assistant was finished or skipped
}

/// Light, dark, or whatever macOS uses.
enum AppTheme: String, CaseIterable {
    case system, light, dark

    static var current: AppTheme {
        UserDefaults.standard.string(forKey: Preferences.theme).flatMap(AppTheme.init) ?? .system
    }

    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// Applies to every window, including Settings and Help.
    @MainActor
    func apply() {
        NSApp.appearance = switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// About Tadpole's credits, under the shared About panel's icon, name and version.
@MainActor
enum TadpoleAbout {
    static var credits: [AboutPanel.Credit] {
        [
            .text(String(localized: "Mod manager for Baldur's Gate 3 on macOS.")),
            .text(String(localized: "Mod pages, files and collections come from Nexus Mods. Not affiliated with Larian Studios or Nexus Mods.")),
        ]
    }
}

enum AppLinks {
    static let scriptExtender = URL(string: "https://github.com/Norbyte/bg3se")!
    static let nexusBG3 = URL(string: "https://www.nexusmods.com/baldursgate3")!
}
