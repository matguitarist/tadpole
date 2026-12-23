// The bar under every page (like Starseed's): the game's and the Script
// Extender's versions with a colored dot (green: fine, yellow: needs
// something, red: missing, gray: not installed), and what Tadpole is doing.

import SwiftUI
import TadpoleCore

struct StatusBar: View {
    var body: some View {
        // A narrow window drops the progress's text, then the notes beside the versions.
        ViewThatFits(in: .horizontal) {
            StatusBarRow(isCompact: false, showsTaskText: true)
            StatusBarRow(isCompact: false, showsTaskText: false)
            StatusBarRow(isCompact: true, showsTaskText: false)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, minHeight: 30)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

private struct StatusBarRow: View {
    @Environment(AppModel.self) private var model
    let isCompact: Bool
    let showsTaskText: Bool

    var body: some View {
        HStack(spacing: 14) {
            GameIndicator(isCompact: isCompact)
            ScriptExtenderIndicator(isCompact: isCompact)
            if let task = model.scriptExtenderTask {
                TaskProgress(text: task, progress: model.scriptExtenderProgress, showsText: showsTaskText)
            } else if model.isCheckingUpdates || model.checkingScriptExtender != nil {
                TaskProgress(text: String(localized: "Checking for updates…"), showsText: showsTaskText)
            }
            Spacer(minLength: 0)
            DownloadsIndicator()
        }
    }
}

/// What Tadpole is doing, with a bar: how far it is, or moving when unknown.
private struct TaskProgress: View {
    let text: String
    var progress: Double?
    let showsText: Bool

    var body: some View {
        Divider().frame(height: 14)
        HStack(spacing: 8) {
            ProgressView(value: progress)
                .progressViewStyle(.linear)
                .frame(width: showsText ? 90 : 50)
                .accessibilityLabel(text)
            if showsText {
                Text(text).font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .help(text)
    }
}

/// Downloads in progress (with overall progress), or the latest one that
/// failed, until dismissed.
private struct DownloadsIndicator: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let active = model.downloads.filter { !$0.isFinished }
        let failed = model.downloads.filter { item in
            if case .failed = item.state { return !item.isFromEarlierLaunch && !model.dismissedDownloadFailures.contains(item.id) }
            return false
        }
        if !active.isEmpty {
            HStack(spacing: 8) {
                ProgressView(value: overallProgress(active)).progressViewStyle(.linear).frame(width: 110)
                Text(active.count == 1 ? String(localized: "Downloading “\(active[0].title)”")
                                       : String(localized: "Downloading \(active.count) mods"))
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
            }
            .help(active.map(\.title).joined(separator: "\n"))
        } else if let last = failed.last, case .failed(let reason) = last.state {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text(failed.count == 1 ? String(localized: "Couldn't install “\(last.title)”")
                                       : String(localized: "\(failed.count) downloads failed"))
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
                Button {
                    model.dismissedDownloadFailures.formUnion(failed.map(\.id))
                } label: {
                    Image(systemName: "xmark").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Dismiss")
            }
            .help(reason)
        } else if model.isInstalling {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Installing…").font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    /// Downloaded share of what's running (waiting ones count as 0).
    private func overallProgress(_ active: [DownloadItem]) -> Double {
        guard !active.isEmpty else { return 0 }
        return active.reduce(0) { $0 + ($1.state == .installing ? 1 : $1.progress) } / Double(active.count)
    }
}

private struct GameIndicator: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let isCompact: Bool

    var body: some View {
        if let version = model.gameVersion {
            let text = model.gameIsRunning ? String(localized: "Baldur's Gate 3 \(version) · Running") : String(localized: "Baldur's Gate 3 \(version)")
            if let update = model.gameUpdate {
                VersionIndicator(color: .yellow, text: text, notes: isCompact ? [] : [String(localized: "update available")],
                                 help: update.explanation(withScriptExtender: model.scriptExtenderIsActive)) {
                    Button("Show in Steam") { openURL(GamePaths.steamPage) }
                }
            } else {
                VersionIndicator(color: .green, text: text, help: String(localized: "The game's version, from Steam."))
            }
        } else {
            VersionIndicator(color: .red, text: String(localized: "Baldur's Gate 3 not found"),
                             help: String(localized: "Install the game through Steam, then run it once."))
        }
    }
}

private struct ScriptExtenderIndicator: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings
    let isCompact: Bool

    var body: some View {
        let installed = model.scriptExtender?.release
        switch model.scriptExtenderState {
        case .notInstalled:
            VersionIndicator(color: .gray, text: String(localized: "Script Extender not installed"),
                             help: String(localized: "Script Extender mods need it for their scripted features. Install the macOS version in Settings.")) {
                Button("Install…") { showSettings() }
            }
        case .needsReapply:
            VersionIndicator(color: .yellow, text: String(localized: "Script Extender \(installed?.version ?? "") · removed by a game update"),
                             help: String(localized: "Steam replaced the game's program. Tadpole applies the Script Extender again when you press Play.")) {
                Button("Apply Again") { model.reapplyScriptExtender() }
                    .disabled(model.scriptExtenderTask != nil || model.gameIsRunning)
            }
        case .active, .installedElsewhere:
            let text = installed.map { String(localized: "Script Extender \($0.version)") } ?? String(localized: "Script Extender")
            let update = model.scriptExtenderUpdate
            let isLimited = model.scriptExtenderSupportsGame == false
            VersionIndicator(color: update != nil || isLimited ? .yellow : .green, text: text,
                             notes: isCompact ? [] : notes(isLimited: isLimited, update: update),
                             help: help(isLimited: isLimited, update: update)) {
                if let update {
                    Button("Update") { model.installScriptExtender(update) }
                        .disabled(model.scriptExtenderTask != nil || model.gameIsRunning)
                }
            }
        }
    }

    private func notes(isLimited: Bool, update: ScriptExtenderRelease?) -> [String] {
        [isLimited ? String(localized: "limited mode") : nil,
         update.map { String(localized: "\($0.version) available") }].compactMap(\.self)
    }

    private func help(isLimited: Bool, update: ScriptExtenderRelease?) -> String {
        var lines: [String] = []
        if isLimited, let build = model.gameBuild {
            lines.append(String(localized: "This release was made for game build \(model.scriptExtenderMadeFor), not \(build): some features are off until a release supports it."))
        }
        if let update {
            lines.append(String(localized: "Version \(update.version) is available."))
        } else if let latest = model.scriptExtenderLatest, latest.version == model.scriptExtender?.release.version,
                  latest.source == model.scriptExtender?.release.source {
            lines.append(String(localized: "It's the latest release."))
        }
        return lines.isEmpty ? String(localized: "The Script Extender is installed.") : lines.joined(separator: "\n")
    }

    private func showSettings() {
        UserDefaults.standard.set("scriptExtender", forKey: Preferences.settingsTab)
        openSettings()
    }
}

extension GameUpdate {
    /// When Steam installs it, and what it can do to the Script Extender.
    func explanation(withScriptExtender: Bool) -> String {
        let when = if let scheduled {
            String(localized: "Steam will update the game on \(scheduled.formatted(date: .long, time: .shortened)), or when you start it.")
        } else {
            String(localized: "Steam has an update for the game and installs it when you start it.")
        }
        guard withScriptExtender else { return when }
        return when + " " + String(localized: "Some Script Extender features may turn off until a release supports the new build.")
    }
}

/// A colored dot, a name and version, what to know about it, and an optional button.
private struct VersionIndicator<Action: View>: View {
    let color: Color
    let text: String
    let notes: [String]
    let help: String
    @ViewBuilder let action: Action

    init(color: Color, text: String, notes: [String] = [], help: String, @ViewBuilder action: () -> Action = { EmptyView() }) {
        self.color = color
        self.text = text
        self.notes = notes
        self.help = help
        self.action = action()
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .shadow(color: color.opacity(0.6), radius: 2)
            Text(([text] + notes).joined(separator: " · "))
                .font(.callout)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .lineLimit(1)
            action
                .buttonStyle(.link)
                .font(.callout)
                .fixedSize()
        }
        .help(help)
    }
}
