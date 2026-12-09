// In-app web browser for Nexus Mods, powered by NexusKitUI.

import NexusKitUI
import SwiftUI
import TadpoleCore

enum BrowserWindow {
    static let id = "nexus"
}

struct BrowserView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var browser = NexusBrowserController()

    var body: some View {
        NexusBrowserView(game: .baldursGate3, controller: browser) {
            if model.nexusAccount.user == nil {
                keyBanner
                Divider()
            } else if let current = model.browserQueue.first {
                queueBanner(current)
                Divider()
            }
        } footer: {
            if !model.downloads.isEmpty {
                Divider()
                DownloadList()
            }
        }
        .onAppear {
            browser.onNXMLink = { _, url in model.handleNXMLink(url) }
            browser.onArchiveDownloaded = { model.installBrowserDownload($0) }
            browser.onDownloadFailed = { model.show("Download Failed", $0) }
            browser.load(model.browserRequest?.url ?? NexusClient.homeURL)
        }
        .onChange(of: model.browserRequest) { _, request in
            if let request { browser.load(request.url) }
        }
        .onChange(of: model.browserDone) {
            // A download started (it goes on in the main window): close,
            // after a moment so the click visibly did something.
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                guard model.browserQueue.isEmpty else { return }
                dismissWindow(id: BrowserWindow.id)
            }
        }
    }

    private func queueBanner(_ current: BrowserQueueItem) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.circle.fill")
                .foregroundStyle(.tint)
                .font(.title3)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(current.title) — \(model.browserQueue.count) left")
                    .font(.headline)
                Text("Click **Slow download** below. The next mod opens by itself once each download starts.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Skip") { model.skipQueuedDownload() }
            Button("Stop", role: .cancel) { model.cancelDownloadQueue() }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var keyBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "key.fill")
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 1) {
                Text("Add your Nexus API key to install mods from here")
                    .font(.headline)
                Text("Then click **Mod Manager Download** on a mod's Files tab: Tadpole downloads and installs it.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            SettingsLink { Text("Settings…") }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

private struct DownloadList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Downloads").font(.headline)
                Spacer()
                if model.downloads.contains(where: \.isFinished) {
                    Button("Clear") { model.clearFinishedDownloads() }
                        .buttonStyle(.link)
                }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(model.downloads) { item in
                        DownloadRow(item: item)
                    }
                }
            }
            .frame(maxHeight: 120)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

struct DownloadRow: View {
    let item: DownloadItem

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            icon
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).lineLimit(1)
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
            Spacer(minLength: 0)
            if item.canCancel {
                Button {
                    item.cancel()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .help("Cancel this download")
            }
        }
    }

    @ViewBuilder
    private var icon: some View {
        switch item.state {
        case .waiting:
            Image(systemName: "clock").foregroundStyle(.secondary)
        case .starting, .installing:
            ProgressView().controlSize(.mini)
        case .downloading:
            ProgressView(value: item.progress).progressViewStyle(.circular).controlSize(.mini)
        case .installed:
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .cancelled:
            Image(systemName: "xmark.circle").foregroundStyle(.secondary)
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
    }

    private var detail: String? {
        switch item.state {
        case .waiting: String(localized: "Waiting for another download to finish…")
        case .cancelled: String(localized: "Cancelled")
        case .starting: String(localized: "Asking Nexus…")
        case .downloading: String(localized: "Downloading… \(item.progress.formatted(.percent.precision(.fractionLength(0))))")
        case .installing: String(localized: "Installing…")
        case .installed(let names): String(localized: "Installed and turned on: \(names.formatted(.list(type: .and)))")
        case .failed(let message): message
        }
    }
}
