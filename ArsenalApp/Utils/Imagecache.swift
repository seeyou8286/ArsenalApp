import SwiftUI

// MARK: - Image Cache

class ImageCache {
    static let shared = ImageCache()
    private var cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 100
        cache.totalCostLimit = 50 * 1024 * 1024 // 50MB
    }

    func get(_ url: String) -> UIImage? {
        cache.object(forKey: url as NSString)
    }

    func set(_ image: UIImage, for url: String) {
        cache.setObject(image, forKey: url as NSString)
    }
}

// MARK: - Cached Async Image

struct CachedAsyncImage: View {
    let url: String
    let size: CGFloat

    @State private var image: UIImage?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size, height: size)
            } else {
                Circle()
                    .fill(Color.gray.opacity(0.15))
                    .frame(width: size, height: size)
                    .overlay(
                        ProgressView()
                            .scaleEffect(0.6)
                    )
            }
        }
        .task {
            await loadImage()
        }
    }

    private func loadImage() async {
        // 先查缓存
        if let cached = ImageCache.shared.get(url) {
            image = cached
            return
        }

        guard let imageURL = URL(string: url) else { return }

        do {
            let (data, _) = try await URLSession.shared.data(from: imageURL)
            if let uiImage = UIImage(data: data) {
                ImageCache.shared.set(uiImage, for: url)
                await MainActor.run {
                    image = uiImage
                }
            }
        } catch {
            // 加载失败静默处理
        }
    }
}
