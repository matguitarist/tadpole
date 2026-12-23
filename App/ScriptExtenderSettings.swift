// Settings → Script Extender: install, update, apply again or remove the
// macOS Script Extender, with what it is and which game build it's made for.

import SwiftUI
import TadpoleCore

struct ScriptExtenderSettings: View {
    @Environment(AppModel.self) private var model
    @AppStorage(Preferences.reportAfterPlaying) private var reportAfterPlaying = true
    @AppStorage(Preferences.scriptExtenderSource) private var source = ScriptExtenderSource.tdimino

    var body: some View {
        Form {
            Section {
                Text("Many mods need Norbyte's Script Extender, which only exists for Windows. **bg3se-macos** is an independent rebuild of it for Macs with Apple silicon. Tadpole can install it into the game, keep it up to date, and apply it again after game updates.")
                    .fixedSize(horizontal: false, vertical: true)
                Text("It's unofficial: made by its own authors, not Norbyte or Larian. Most of the Windows version works, not all of it. Back up your saves before playing with Script Extender mods.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section("Status") {
                LabeledContent("Script Extender") {
                    statusLabel
                }
                if let build = model.gameBuild {
                    LabeledContent("Game build") { Text(verbatim: build) }
                }
                if let installed = model.scriptExtender?.release.source {
                    LabeledContent("Installed from") { Text(verbatim: installed.repository) }
                }
                compatibility
                if model.scriptExtenderIsActive, let update = model.gameUpdate { warning(Text(update.explanation(withScriptExtender: true))) }
                if let task = model.scriptExtenderTask {
                    HStack {
                        if let progress = model.scriptExtenderProgress {
                            ProgressView(value: progress).frame(width: 120)
                        } else {
                            ProgressView().controlSize(.small)
                        }
                        Text(task).foregroundStyle(.secondary)
                    }
                }
                actions
            }

            Section("Source") {
                Picker("Get it from", selection: $source) {
                    Text("tdimino (original)").tag(ScriptExtenderSource.tdimino)
                    Text("mageweaver (fork)").tag(ScriptExtenderSource.mageweaver)
                }
                .disabled(model.scriptExtenderTask != nil)
                .onChange(of: source) { Task { await model.scriptExtenderSourceChanged() } }
                Text(source == .tdimino
                     ? "The original project."
                     : "A separate version of the original, with its own fixes and version numbers. Mods can behave differently with it: back up your saves before switching.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Link("About bg3se-macos", destination: source.projectURL)
            }

            Section {
                Toggle("Notify me about errors and crashes after playing", isOn: $reportAfterPlaying)
            } header: {
                Text("After Playing")
            } footer: {
                Text("When the game quits, Tadpole reads the Script Extender's log and looks for a crash report. If something went wrong, a notification opens the log.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Latest Release") {
                if let latest = model.scriptExtenderLatest {
                    LabeledContent("Version") {
                        Text(verbatim: latest.version)
                    }
                    LabeledContent("Published") {
                        Text(latest.publishedAt, format: .dateTime.year().month().day())
                    }
                    LabeledContent("Made for game build") {
                        if latest.gameBuilds.isEmpty {
                            Text("Not in its release notes")
                        } else {
                            Text(verbatim: latest.gameBuilds.joined(separator: ", "))
                        }
                    }
                    Link("Release Notes", destination: latest.pageURL)
                }
                HStack(spacing: 10) {
                    Button("Check Now") { Task { await model.checkScriptExtenderRelease() } }
                        .disabled(model.checkingScriptExtender != nil)
                    checkStatus
                }
            }

            Section {
                Button("Show Script Extender Logs") {
                    let folder = ScriptExtenderMac.logsFolder
                    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    NSWorkspace.shared.open(folder)
                }
            } footer: {
                Text("Tadpole adds the Script Extender to the game's program and keeps the original next to it. Steam replaces the program when the game updates: Tadpole applies the Script Extender again before you press Play, or from the Load Order page. Remove puts the original back.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .task {
            model.refreshScriptExtenderState()
            if model.scriptExtenderLatest == nil { await model.checkScriptExtenderRelease() }
        }
    }

    @ViewBuilder
    private var statusLabel: some View {
        switch model.scriptExtenderState {
        case .notInstalled:
            Text("Not installed").foregroundStyle(.secondary)
        case .active:
            Label(String(localized: "Version \(model.scriptExtender?.release.version ?? "") installed"), systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .needsReapply:
            Label("Needs to be applied again after a game update", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
        case .installedElsewhere:
            Label("Installed outside Tadpole", systemImage: "checkmark.circle")
                .foregroundStyle(.secondary)
        }
    }

    /// Beside Check Now: a bar while GitHub is asked, then how it went.
    @ViewBuilder
    private var checkStatus: some View {
        if model.checkingScriptExtender != nil {
            ProgressView().progressViewStyle(.linear).frame(width: 120)
            Text("Checking…").foregroundStyle(.secondary)
        } else if let error = model.scriptExtenderCheckError {
            Label("Couldn't check: \(error)", systemImage: "exclamationmark.triangle")
                .font(.callout)
                .foregroundStyle(.orange)
        } else if let date = model.lastScriptExtenderCheck {
            Text("Checked \(date.formatted(date: .omitted, time: .shortened))").foregroundStyle(.secondary)
        } else {
            Text("Not checked yet.").foregroundStyle(.secondary)
        }
    }

    /// The installed Script Extender, or else the latest release, doesn't
    /// support the game's build.
    @ViewBuilder
    private var compatibility: some View {
        if model.scriptExtenderState != .notInstalled {
            if model.scriptExtenderSupportsGame == false {
                warning(Text("The installed Script Extender was made for game build \(model.scriptExtenderMadeFor), not yours. It runs in a limited mode, with some features off, until a release supports your build."))
            }
        } else if let build = model.gameBuild, let latest = model.scriptExtenderLatest, latest.supports(gameBuild: build) == false {
            warning(Text("Version \(latest.version) was made for game build \(latest.gameBuilds.joined(separator: ", ")), not yours. It may run in a limited mode, with some features off, until a release supports your build."))
        }
    }

    private func warning(_ text: Text) -> some View {
        Label { text } icon: { Image(systemName: "exclamationmark.triangle") }
            .font(.callout)
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var actions: some View {
        let busy = model.scriptExtenderTask != nil
        HStack {
            switch model.scriptExtenderState {
            case .notInstalled:
                Button("Install Script Extender") { model.installScriptExtender(model.scriptExtenderLatest) }
                    .disabled(busy || model.scriptExtenderGame == nil)
            case .needsReapply:
                Button("Apply Again") { model.reapplyScriptExtender() }.disabled(busy)
            case .active, .installedElsewhere:
                if let other = model.scriptExtenderSwitch {
                    Button("Switch to \(other.source?.owner ?? "") \(other.version)") { model.installScriptExtender(other) }
                        .disabled(busy)
                } else if let update = model.scriptExtenderUpdate ?? (model.scriptExtenderState == .installedElsewhere ? model.scriptExtenderLatest : nil) {
                    Button(model.scriptExtenderState == .installedElsewhere
                           ? String(localized: "Install \(update.version) with Tadpole")
                           : String(localized: "Update to \(update.version)")) {
                        model.installScriptExtender(update)
                    }
                    .disabled(busy)
                }
            }
            Spacer()
            if model.scriptExtenderState != .notInstalled {
                Button("Remove…", role: .destructive) { confirmRemove = true }
                    .disabled(busy)
            }
        }
        .confirmationDialog("Remove the Script Extender?", isPresented: $confirmRemove) {
            Button("Remove", role: .destructive) { model.removeScriptExtender() }
        } message: {
            Text("The game's original program is put back. Script Extender mods stay installed, but their scripted features stop working.")
        }
    }

    @State private var confirmRemove = false
}
