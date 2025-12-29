//
//  ImageCache.swift
//  CineProof
//
//  Local image cache for posters
//

import Foundation
import UIKit

class ImageCache {
    static let shared = ImageCache()

    private let fileManager = FileManager.default
    private let cacheDirectory: URL

    private init() {
        let cachesDir = FileManager.cachesDirectory
        cacheDirectory = cachesDir.appendingPathComponent(Constants.Cache.imagesCacheName, isDirectory: true)

        // Create cache directory if it doesn't exist
        if !fileManager.fileExists(atPath: cacheDirectory.path) {
            try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        }

        // Clean old cache on init
        Task {
            await cleanOldCache()
        }
    }

    // MARK: - Cache Operations

    /// Save image to cache
    func cache(_ image: UIImage, forKey key: String) {
        let fileURL = cacheDirectory.appendingPathComponent(cacheKey(for: key))

        guard let data = image.jpegData(compressionQuality: Constants.ImageProcessing.compressionQuality) else {
            return
        }

        try? data.write(to: fileURL)
    }

    /// Retrieve image from cache
    func retrieveImage(forKey key: String) -> UIImage? {
        let fileURL = cacheDirectory.appendingPathComponent(cacheKey(for: key))

        guard fileManager.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }

        // Update access date
        try? fileManager.setAttributes([.modificationDate: Date()], ofItemAtPath: fileURL.path)

        return image
    }

    /// Check if image exists in cache
    func imageExists(forKey key: String) -> Bool {
        let fileURL = cacheDirectory.appendingPathComponent(cacheKey(for: key))
        return fileManager.fileExists(atPath: fileURL.path)
    }

    /// Remove image from cache
    func removeImage(forKey key: String) {
        let fileURL = cacheDirectory.appendingPathComponent(cacheKey(for: key))
        try? fileManager.removeItem(at: fileURL)
    }

    /// Clear all cache
    func clearCache() {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory,
                                                               includingPropertiesForKeys: nil) else {
            return
        }

        for file in files {
            try? fileManager.removeItem(at: file)
        }
    }

    /// Get cache size in bytes
    func getCacheSize() -> Int64 {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory,
                                                               includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }

        var totalSize: Int64 = 0

        for file in files {
            if let attributes = try? fileManager.attributesOfItem(atPath: file.path),
               let fileSize = attributes[.size] as? Int64 {
                totalSize += fileSize
            }
        }

        return totalSize
    }

    // MARK: - Cache Management

    /// Clean cache older than max age
    private func cleanOldCache() async {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory,
                                                               includingPropertiesForKeys: [.contentModificationDateKey]) else {
            return
        }

        let maxAge = Date().addingTimeInterval(-Constants.Cache.maxCacheAge)

        for file in files {
            if let attributes = try? fileManager.attributesOfItem(atPath: file.path),
               let modificationDate = attributes[.modificationDate] as? Date,
               modificationDate < maxAge {
                try? fileManager.removeItem(at: file)
            }
        }
    }

    /// Clean cache if exceeds max size
    func cleanIfNeeded() async {
        let currentSize = getCacheSize()

        guard currentSize > Constants.Cache.maxCacheSize else {
            return
        }

        // Get all files sorted by modification date (oldest first)
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory,
                                                               includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]) else {
            return
        }

        let sortedFiles = files.sorted { file1, file2 in
            let date1 = (try? fileManager.attributesOfItem(atPath: file1.path))?[.modificationDate] as? Date ?? Date.distantPast
            let date2 = (try? fileManager.attributesOfItem(atPath: file2.path))?[.modificationDate] as? Date ?? Date.distantPast
            return date1 < date2
        }

        var sizeToFree = currentSize - Int64(Double(Constants.Cache.maxCacheSize) * 0.8) // Clean to 80%

        for file in sortedFiles {
            guard sizeToFree > 0 else { break }

            if let attributes = try? fileManager.attributesOfItem(atPath: file.path),
               let fileSize = attributes[.size] as? Int64 {
                try? fileManager.removeItem(at: file)
                sizeToFree -= fileSize
            }
        }
    }

    // MARK: - Private Helpers

    private func cacheKey(for key: String) -> String {
        // Convert to safe filename
        return key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key
    }

    /// Format cache size for display
    func formattedCacheSize() -> String {
        let size = getCacheSize()
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }
}

// MARK: - ImageCache Extension for TMDB
extension ImageCache {
    /// Cache key for TMDB poster
    func tmdbPosterKey(filmID: Int) -> String {
        return "tmdb_poster_\(filmID)"
    }

    /// Cache poster for TMDB film
    func cacheTMDBPoster(_ image: UIImage, filmID: Int) {
        cache(image, forKey: tmdbPosterKey(filmID: filmID))
    }

    /// Retrieve cached TMDB poster
    func retrieveTMDBPoster(filmID: Int) -> UIImage? {
        return retrieveImage(forKey: tmdbPosterKey(filmID: filmID))
    }
}
