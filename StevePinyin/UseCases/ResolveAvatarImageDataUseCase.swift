import Foundation
import ImageIO
import SwiftUI
import UIKit
import UniformTypeIdentifiers

protocol AvatarImageDataResolving: Sendable {
    func imageData(for icon: Icon) async throws -> Data
}

final class AvatarImageDataResolverUseCase: AvatarImageDataResolving, Sendable {
    private static let maxAvatarPixelDimension = 512
    private static let maxEncodedAvatarBytes = 250 * 1024
    private static let safeDirectContactImageUTIs: Set<String> = [
        UTType.jpeg.identifier,
        UTType.png.identifier,
    ]
    private let cache = AvatarImageDataCache()
    private let session: URLSession

    init(session: URLSession = AvatarNetworkConfiguration.session) {
        self.session = session
    }

    func imageData(for icon: Icon) async throws -> Data {
        if let cachedData = cache.data(for: icon) {
            return cachedData
        }

        if icon.isSystemIcon {
            guard let symbolName = icon.systemSymbolName else {
                throw NSError(
                    domain: "AvatarError",
                    code: 4,
                    userInfo: [NSLocalizedDescriptionKey: "Invalid system icon name"]
                )
            }
            let data = try await generateSystemIconData(symbolName: symbolName)
            cache.store(data, for: icon)
            return data
        }

        guard let url = icon.remoteURL else {
            throw NSError(
                domain: "AvatarError",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid URL format", comment: "")]
            )
        }

        let rawData = try await downloadRemoteImageData(from: url)
        let normalizedData = try Self.normalizeAvatarImageData(rawData)
        cache.store(normalizedData, for: icon)
        return normalizedData
    }

    private func downloadRemoteImageData(from url: URL) async throws -> Data {
        let candidates = GitHubMirrorURLResolver.candidateURLs(for: url)
        var lastError: Error?

        for candidate in candidates {
            try Task.checkCancellation()
            do {
                var request = URLRequest(url: candidate)
                request.timeoutInterval = 15
                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse,
                      (200 ... 299).contains(httpResponse.statusCode) else {
                    lastError = NSError(
                        domain: "AvatarError",
                        code: 2,
                        userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid server response", comment: "")]
                    )
                    continue
                }

                guard data.isEmpty == false else {
                    lastError = NSError(
                        domain: "AvatarError",
                        code: 7,
                        userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid image data", comment: "")]
                    )
                    continue
                }

                return data
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error
            }
        }

        throw lastError ?? NSError(
            domain: "AvatarError",
            code: 2,
            userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid server response", comment: "")]
        )
    }

    static func normalizeAvatarImageData(_ data: Data) throws -> Data {
        try autoreleasepool {
            guard data.isEmpty == false else {
                throw NSError(
                    domain: "AvatarError",
                    code: 7,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid image data", comment: "")]
                )
            }

            guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
                  let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  let pixelWidth = properties[kCGImagePropertyPixelWidth] as? Int,
                  let pixelHeight = properties[kCGImagePropertyPixelHeight] as? Int,
                  pixelWidth > 0,
                  pixelHeight > 0
            else {
                throw NSError(
                    domain: "AvatarError",
                    code: 7,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid image data", comment: "")]
                )
            }

            let sourceUTI = CGImageSourceGetType(source) as String?
            let isSafeDirectFormat = sourceUTI.map { safeDirectContactImageUTIs.contains($0) } ?? false

            if isSafeDirectFormat && max(pixelWidth, pixelHeight) <= maxAvatarPixelDimension && data.count <= maxEncodedAvatarBytes {
                return data
            }

            guard let downsampled = AvatarImageDownsampler.downsample(data: data, maxPixelSize: maxAvatarPixelDimension),
                  let encoded = downsampled.jpegData(compressionQuality: 0.82) ?? downsampled.pngData(),
                  encoded.isEmpty == false
            else {
                throw NSError(
                    domain: "AvatarError",
                    code: 7,
                    userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid image data", comment: "")]
                )
            }

            return encoded
        }
    }

    private func generateSystemIconData(symbolName: String) async throws -> Data {
        try await MainActor.run {
            try autoreleasepool {
                let image = Image(systemName: symbolName)
                    .font(.system(size: 100, weight: .medium))
                    .foregroundColor(.black)

                let renderer = ImageRenderer(content: image)
                renderer.scale = 3.0

                guard let uiImage = renderer.uiImage else {
                    throw NSError(
                        domain: "AvatarError",
                        code: 3,
                        userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Could not create system icon", comment: "")]
                    )
                }

                guard let data = uiImage.pngData(), !data.isEmpty else {
                    throw NSError(
                        domain: "AvatarError",
                        code: 4,
                        userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Could not convert system icon to PNG data", comment: "")]
                    )
                }

                return data
            }
        }
    }
}

private final class AvatarImageDataCache: @unchecked Sendable {
    private let cache = NSCache<NSString, NSData>()
    private var memoryWarningObserver: NSObjectProtocol?

    init() {
        cache.countLimit = 120
        cache.totalCostLimit = 20 * 1024 * 1024
        memoryWarningObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.cache.removeAllObjects()
        }
    }

    deinit {
        if let observer = memoryWarningObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    func data(for icon: Icon) -> Data? {
        cache.object(forKey: cacheKey(for: icon)) as Data?
    }

    func store(_ data: Data, for icon: Icon) {
        cache.setObject(data as NSData, forKey: cacheKey(for: icon), cost: max(data.count, 1))
    }

    private func cacheKey(for icon: Icon) -> NSString {
        "\(icon.url)|\(icon.name)" as NSString
    }
}
