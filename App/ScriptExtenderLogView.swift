// The Script Extender Log page: LogKit's viewer (levels, problems, search,
// Clear, follow live, copy and export) with what only Tadpole knows: the
// session's version and mods, limited mode, and mods listed by mistake.

import LogKitUI
import SwiftUI
import TadpoleCore

extension LogViewerModel {
    private static let hideRepeatsKey = "hideRepeatedLogLines"

    /// The latest session (followed as new ones start) and the earlier ones.
    static func scriptExtender() -> LogViewerModel {
        let model = LogViewerModel(file: LogFileSource(
            files: [.init(String(localized: "Latest Session"), url: ScriptExtenderLog.latestURL)],
            folder: ScriptExtenderMac.logsFolder,
            sessionPrefix: "bg3se_",
            parser: ScriptExtenderLog.parser { ($0.headerFacts, $0.findings) },
            // It logs about 6 MB an hour, and names its version and mods at
            // the start only: reads long sessions whole.
            maxBytes: 64 << 20))
        // Debug starts hidden, and so do messages logged over and over ("Lua
        // context changed" comes ten times a second).
        model.filter.levels = [.info, .warning, .error, .critical]
        model.filter.repeatLimit = 50
        model.filter.collapseRepeats = UserDefaults.standard.object(forKey: hideRepeatsKey) as? Bool ?? true
        model.defaultFilter = model.filter
        return model
    }

    fileprivate func rememberHideRepeats() {
        UserDefaults.standard.set(filter.collapseRepeats, forKey: Self.hideRepeatsKey)
    }
}

/// In plain words, worked out while the log is read, off the main thread.
extension ScriptExtenderLog {
    fileprivate static let limitedMode = "limitedMode"

    fileprivate var headerFacts: [LogMetadata] {
        var facts = [LogMetadata(version.map { "BG3SE-macOS \($0)" } ?? "BG3SE-macOS", symbol: "gearshape.2")]
        if let session { facts.append(LogMetadata(String(localized: "Session started \(session)"), symbol: "clock")) }
        facts.append(LogMetadata(String(localized: "Mods loaded: \(enabledMods.count)"), symbol: "shippingbox"))
        facts.append(LogMetadata(String(localized: "Script Extender mods: \(scriptExtenderMods.count)"), symbol: "curlybraces"))
        return facts
    }

    fileprivate var findings: [LogInsight] {
        var findings: [LogInsight] = []
        // The game build isn't one this release supports: what's off.
        if let build = unsupportedBuild {
            findings.append(LogInsight(
                id: Self.limitedMode, level: .warning,
                title: String(localized: "Limited mode: this release was made for game build \(build.expected), and yours is \(build.detected)."),
                detail: disabledFeatures.isEmpty ? "" : String(localized: "Turned off: \(disabledFeatures.formatted(.list(type: .and))). Mods that use these won't fully work until a release supports your build.")))
        }
        // The Script Extender listed mods with another mod's scripts.
        if !misattributed.isEmpty {
            let pairs = misattributed.sorted { $0.key < $1.key }
            findings.append(LogInsight(
                id: "misattributed", level: .info,
                title: String(localized: "Mods listed as Script Extender mods by mistake"),
                detail: String(localized: "The Script Extender also listed \(pairs.map(\.key).formatted(.list(type: .and))) as Script Extender mods, by mistake: it matched them to the scripts of \(Set(pairs.map(\.value)).sorted().formatted(.list(type: .and))). They don't use the Script Extender and aren't counted.")))
        }
        return findings
    }
}

struct ScriptExtenderLogView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let log = model.scriptExtenderLog
        LogViewer(model: log, options: options)
            .navigationTitle("Script Extender Log")
            .onChange(of: log.filter.collapseRepeats) { log.rememberHideRepeats() }
    }

    private var options: LogViewerOptions {
        let isMissing = model.scriptExtenderState == .notInstalled
        return LogViewerOptions(
            emptyTitle: String(localized: "No Script Extender Log Yet"),
            emptyMessage: isMissing
                ? String(localized: "The Script Extender writes a log each time the game runs with it, like SMAPI's for Stardew Valley: which mods it loaded and what went wrong. Install it in Settings first.")
                : String(localized: "Play once with the Script Extender: its log appears here, updating while you play."),
            emptyActions: isMissing ? { AnyView(settingsButton) } : nil,
            insightsTitle: String(localized: "What the Script Extender is telling you"),
            insightActions: { insight in
                insight.id == ScriptExtenderLog.limitedMode ? AnyView(settingsButton) : AnyView(EmptyView())
            },
            sourceColor: color)
    }

    private var settingsButton: some View {
        Button("Open Script Extender Settings") {
            UserDefaults.standard.set("scriptExtender", forKey: Preferences.settingsTab)
            openSettings()
        }
    }

    /// A color per part of the Script Extender, so messages from the same
    /// part are easy to follow; mods are in the text's own color.
    private func color(of source: String) -> Color {
        switch source {
        case "Lua": .blue
        case "Mod": .green
        case "Osiris": .purple
        case "Entity": .teal
        case "Stats": .orange
        case "Core": .gray
        case "Console": .indigo
        case "Hooks": .pink
        case "Events": .mint
        case "Net": .cyan
        case "Timer": .brown
        case "Persist": .yellow
        case "Game": .red
        default: .primary
        }
    }
}
