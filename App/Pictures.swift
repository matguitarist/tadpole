// Mod pictures from Nexus (from Starseed): decoded once and kept, and the
// large picture at the top of the details panel.

import PictureKitUI
import SwiftUI

/// Decoded Nexus pictures kept in PictureCache (bounded memory, decoded at display size off the main thread).
@MainActor
final class ImageCache {
    static let shared = ImageCache()
    private var loading: [String: Task<CGImage?, Never>] = [:]

    func cached(_ url: URL, maxPixels: Int = 1024) -> CGImage? {
        PictureCache.shared.cached(PictureSource(id: url.absoluteString) { _ in nil }, maxPixels: maxPixels)
    }

    func image(for url: URL, maxPixels: Int = 1024) async -> CGImage? {
        if let hit = cached(url, maxPixels: maxPixels) { return hit }
        let key = "\(PictureCache.step(maxPixels))|\(url.absoluteString)"
        if let task = loading[key] { return await task.value }
        let task = Task<CGImage?, Never> {
            guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
            let source = PictureSource.data(id: url.absoluteString) { data }
            return await PictureCache.shared.image(source, maxPixels: maxPixels)
        }
        loading[key] = task
        let image = await task.value
        loading[key] = nil
        return image
    }
}

/// A picture as wide as its container, in its own shape: landscape pictures
/// fill the width; portrait ones are shown whole (up to 4:5), over a blurred
/// copy of themselves.
struct ShapedPicture: View {
    let url: URL
    var cornerRadius: CGFloat = 8
    @State private var image: CGImage?

    /// Tallest box for portrait pictures (width / height).
    private static let tallestAspect: CGFloat = 0.8

    var body: some View {
        Group {
            if let image, image.width > 0, image.height > 0 {
                let aspect = CGFloat(image.width) / CGFloat(image.height)
                ZStack {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .blur(radius: 24)
                        .opacity(0.6)
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                }
                .frame(maxWidth: .infinity)
                .aspectRatio(max(aspect, Self.tallestAspect), contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            } else {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.quaternary.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .frame(height: 150)
            }
        }
        .task(id: url) {
            image = ImageCache.shared.cached(url, maxPixels: 1024)
            if image == nil { image = await ImageCache.shared.image(for: url, maxPixels: 1024) }
        }
    }
}

/// A mod's small picture in a list row (cached); a puzzle piece meanwhile and
/// for mods without one.
struct ModThumbnail: View {
    let url: URL?
    @State private var image: CGImage?

    var body: some View {
        // An overlay takes the frame's size, so wide pictures are cropped.
        RoundedRectangle(cornerRadius: 4)
            .fill(.quaternary.opacity(0.5))
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1).resizable().aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: "puzzlepiece.extension").foregroundStyle(.tertiary).imageScale(.small)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .task(id: url) {
                guard let url else { image = nil; return }
                image = ImageCache.shared.cached(url, maxPixels: 256)
                if image == nil { image = await ImageCache.shared.image(for: url, maxPixels: 256) }
            }
    }
}
