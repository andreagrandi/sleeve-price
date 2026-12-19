import Photos
import UIKit

/// Supplies the newest library photo for the library button, without ever asking for permission.
protocol LatestPhotoThumbnail: Sendable {
    func load() async -> UIImage?
}

struct NoLatestPhoto: LatestPhotoThumbnail {
    func load() async -> UIImage? { nil }
}

/// Reads the newest image only when the user has already granted full or limited access.
struct PhotoKitLatestPhoto: LatestPhotoThumbnail {
    func load() async -> UIImage? {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .authorized || status == .limited else { return nil }
        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        fetchOptions.fetchLimit = 1
        guard let asset = PHAsset.fetchAssets(with: .image, options: fetchOptions).firstObject else { return nil }

        let requestOptions = PHImageRequestOptions()
        requestOptions.isNetworkAccessAllowed = false
        requestOptions.deliveryMode = .highQualityFormat
        requestOptions.resizeMode = .fast
        return await withCheckedContinuation { continuation in
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: 96, height: 96),
                contentMode: .aspectFill,
                options: requestOptions
            ) { image, info in
                // Skip the low-quality callback, the final one follows.
                if info?[PHImageResultIsDegradedKey] as? Bool == true { return }
                continuation.resume(returning: image)
            }
        }
    }
}
