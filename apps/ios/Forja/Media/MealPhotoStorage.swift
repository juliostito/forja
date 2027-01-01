import Foundation
import UIKit
/// Guarda opcionalmente fotos de comidas solo dentro de Documents/ForjaMealPhotos, con borrado individual o total.
enum MealPhotoStorage {
    private static let folderName = "ForjaMealPhotos"
    private static var directoryURL: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent(folderName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
    static func save(jpegData: Data) throws -> String {
        let filename = "meal-\(UUID().uuidString).jpg"
        let url = directoryURL.appendingPathComponent(filename)
        try jpegData.write(to: url, options: [.atomic, .completeFileProtection])
        return filename
    }
    static func loadImage(filename: String) -> UIImage? {
        let url = directoryURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
    static func delete(filename: String) {
        let url = directoryURL.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: url)
    }
    static func deleteAll() {
        let dir = directoryURL
        guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else {
            return
        }
        for file in files {
            try? FileManager.default.removeItem(at: file)
        }
    }
    static func savedCount() -> Int {
        let files = try? FileManager.default.contentsOfDirectory(at: directoryURL, includingPropertiesForKeys: nil)
        return files?.count ?? 0
    }
}
