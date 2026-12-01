import Foundation
import ImageIO
import SwiftUI
import UIKit

protocol AvatarImageDataResolving {
    func imageData(for icon: Icon) async throws -> Data
}

final class AvatarImageDataResolverUseCase: AvatarImageDataResolving {
    private static let maxAvatarPixelDimension = 512
    private static let maxEncodedAvatarBytes = 300 * 1024
    private let cache = AvatarImageDataCache()

    func imageData(for icon: Icon) async throws -> Data {
        if let cachedData = await cache.data(for: icon) {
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
            await cache.store(data, for: icon)
            return data
        }

        guard let url = icon.remoteURL else {
            throw NSError(
                domain: "AvatarError",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid URL format", comment: "")]
            )
        }

        let (data, response) = try await AvatarNetworkConfiguration.session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200 ... 299).contains(httpResponse.statusCode) else
        {
            throw NSError(
                domain: "AvatarError",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Invalid server response", comment: "")]
            )
        }

        let normalizedData = try Self.normalizeAvatarImageData(data)
        await cache.store(normalizedData, for: icon)
        return normalizedData
    }

    private static func normalizeAvatarImageData(_ data: Data) throws -> Data {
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

        if max(pixelWidth, pixelHeight) <= maxAvatarPixelDimension && data.count <= maxEncodedAvatarBytes {
            return data
        }

        guard let downsampled = AvatarImageDownsampler.downsample(data: data, maxPixelSize: maxAvatarPixelDimension),
              let encoded = downsampled.jpegData(compressionQuality: 0.85) ?? downsampled.pngData()
        else {
            return data
        }

        return encoded
    }

    private func generateSystemIconData(symbolName: String) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                let image = Image(systemName: symbolName)
                    .font(.system(size: 100, weight: .medium))
                    .foregroundColor(.black)

                let renderer = ImageRenderer(content: image)
                renderer.scale = 3.0

                if let uiImage = renderer.uiImage {
                    if let data = uiImage.pngData() {
                        continuation.resume(returning: data)
                    } else {
                        continuation.resume(
                            throwing: NSError(
                                domain: "AvatarError",
                                code: 4,
                                userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Could not convert system icon to PNG data", comment: "")]
                            )
                        )
                    }
                } else {
                    continuation.resume(
                        throwing: NSError(
                            domain: "AvatarError",
                            code: 3,
                            userInfo: [NSLocalizedDescriptionKey: NSLocalizedString("Could not create system icon", comment: "")]
                        )
                    )
                }
            }
        }
    }
}

private actor AvatarImageDataCache {
    private var storage: [Icon: Data] = [:]

    func data(for icon: Icon) -> Data? {
        storage[icon]
    }

    func store(_ data: Data, for icon: Icon) {
        storage[icon] = data
    }
}
