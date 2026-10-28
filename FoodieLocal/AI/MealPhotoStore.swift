import Foundation
import SwiftData

struct MealPhotoStore {
    private let fileManager: FileManager
    private let rootURL: URL

    init(
        fileManager: FileManager = .default,
        rootURL: URL? = nil
    ) {
        self.fileManager = fileManager
        self.rootURL = rootURL ?? Self.defaultRootURL(fileManager: fileManager)
    }

    func save(data: Data, mimeType: String) throws -> String {
        guard !data.isEmpty, mimeType.hasPrefix("image/") else {
            throw AIProviderError.invalidImage
        }

        let directory = rootURL.appendingPathComponent("MealPhotos", isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let relativePath = "MealPhotos/\(UUID().uuidString).\(Self.fileExtension(for: mimeType))"
        let fileURL = rootURL.appendingPathComponent(relativePath)
        try data.write(to: fileURL, options: .atomic)
        return relativePath
    }

    func saveIfEnabled(data: Data, mimeType: String, enabled: Bool) throws -> String? {
        guard enabled else { return nil }
        return try save(data: data, mimeType: mimeType)
    }

    func load(relativePath: String) throws -> Data {
        try Data(contentsOf: rootURL.appendingPathComponent(relativePath))
    }

    func remove(relativePath: String) throws {
        let fileURL = rootURL.appendingPathComponent(relativePath)
        guard fileManager.fileExists(atPath: fileURL.path) else { return }
        try fileManager.removeItem(at: fileURL)
    }

    private static func defaultRootURL(fileManager: FileManager) -> URL {
        let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return baseURL.appendingPathComponent("FoodieLocal", isDirectory: true)
    }

    private static func fileExtension(for mimeType: String) -> String {
        switch mimeType.lowercased() {
        case "image/png": "png"
        case "image/webp": "webp"
        case "image/heic": "heic"
        case "image/heif": "heif"
        case "image/gif": "gif"
        default: "jpg"
        }
    }
}

enum MealDeletionResult: Equatable {
    case deleted
    case deletedButPhotoCleanupFailed
}

@MainActor
enum MealEntryDeletion {
    static func delete(
        _ meal: MealEntry,
        in modelContext: ModelContext,
        photoStore: MealPhotoStore = MealPhotoStore()
    ) throws -> MealDeletionResult {
        let imageLocalPath = meal.imageLocalPath
        modelContext.delete(meal)

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }

        guard let imageLocalPath else { return .deleted }
        do {
            try photoStore.remove(relativePath: imageLocalPath)
            return .deleted
        } catch {
            return .deletedButPhotoCleanupFailed
        }
    }
}

enum MealImageData {
    static func mimeType(for data: Data) -> String? {
        guard data.count >= 12 else { return nil }
        let bytes = [UInt8](data.prefix(12))

        if bytes.starts(with: [0xFF, 0xD8, 0xFF]) {
            return "image/jpeg"
        }
        if bytes.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) {
            return "image/png"
        }
        if bytes.starts(with: [0x47, 0x49, 0x46, 0x38]) {
            return "image/gif"
        }
        if bytes.starts(with: [0x52, 0x49, 0x46, 0x46]) && bytes[8..<12].elementsEqual([0x57, 0x45, 0x42, 0x50]) {
            return "image/webp"
        }
        if bytes[4..<8].elementsEqual([0x66, 0x74, 0x79, 0x70]) {
            let brand = String(decoding: bytes[8..<12], as: UTF8.self)
            if ["heic", "heix", "hevc", "hevx"].contains(brand) {
                return "image/heic"
            }
            if brand == "mif1" {
                return "image/heif"
            }
        }
        return nil
    }
}
