import Photos
import UIKit

enum PhotoSaveError: LocalizedError {
    case accessDenied

    var errorDescription: String? {
        "Немає доступу до Фото. Дозвольте його в Параметрах → Конфіденційність → Фото."
    }
}

/// Збереження зображення у Фотогалерею (системний ресурс).
/// Потребує ключа NSPhotoLibraryAddUsageDescription в Info.plist.
enum PhotoSaver {
    static func save(_ image: UIImage) async throws {
        // Просимо лише дозвіл «додавати фото» — це мінімально необхідний доступ.
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw PhotoSaveError.accessDenied
        }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }
}
