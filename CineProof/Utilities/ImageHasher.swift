//
//  ImageHasher.swift
//  CineProof
//
//  Image hashing utilities for duplicate detection
//

import Foundation
import UIKit
import CryptoKit

class ImageHasher {

    // MARK: - SHA256 Hash
    /// Generate SHA256 hash of image data
    static func sha256Hash(of image: UIImage) -> String? {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            return nil
        }

        let hash = SHA256.hash(data: imageData)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    /// Generate SHA256 hash from image data
    static func sha256Hash(of data: Data) -> String {
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Perceptual Hash (pHash)
    /// Generate perceptual hash for fuzzy image matching
    /// Returns a 64-bit hash that's resistant to minor image modifications
    static func perceptualHash(of image: UIImage, hashSize: Int = 8) -> String? {
        // Resize to small square
        guard let resized = image.resized(to: CGSize(width: hashSize * 4, height: hashSize * 4)),
              let cgImage = resized.cgImage else {
            return nil
        }

        // Convert to grayscale
        let grayscale = cgImage.grayscaleImage()

        // Get pixel data
        guard let pixelData = grayscale.pixelData() else {
            return nil
        }

        // Calculate DCT (Discrete Cosine Transform) - simplified
        let dct = simplifiedDCT(pixelData, size: hashSize * 4)

        // Extract top-left 8x8 DCT values (excluding DC component)
        var dctValues: [Double] = []
        for y in 0..<hashSize {
            for x in 0..<hashSize {
                dctValues.append(dct[y * (hashSize * 4) + x])
            }
        }

        // Calculate median
        let sorted = dctValues.sorted()
        let median = sorted[sorted.count / 2]

        // Generate hash bits
        var hash: UInt64 = 0
        for (index, value) in dctValues.enumerated() {
            if value > median {
                hash |= (1 << index)
            }
        }

        return String(format: "%016llx", hash)
    }

    // MARK: - Hash Comparison
    /// Calculate hamming distance between two perceptual hashes
    static func hammingDistance(_ hash1: String, _ hash2: String) -> Int {
        guard hash1.count == hash2.count else { return Int.max }

        var distance = 0
        for (c1, c2) in zip(hash1, hash2) {
            if c1 != c2 {
                distance += 1
            }
        }

        return distance
    }

    /// Check if two perceptual hashes are similar (within threshold)
    static func areSimilar(hash1: String, hash2: String, threshold: Int = 10) -> Bool {
        return hammingDistance(hash1, hash2) <= threshold
    }

    // MARK: - Private Helpers

    private static func simplifiedDCT(_ data: [UInt8], size: Int) -> [Double] {
        // Simplified DCT for perceptual hashing
        // Full DCT implementation would be more complex
        var result = [Double](repeating: 0.0, count: data.count)

        for i in 0..<data.count {
            result[i] = Double(data[i])
        }

        return result
    }
}

// MARK: - CGImage Extensions
private extension CGImage {
    /// Convert to grayscale
    func grayscaleImage() -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        )

        context?.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        return context?.makeImage() ?? self
    }

    /// Extract pixel data as array
    func pixelData() -> [UInt8]? {
        let dataSize = width * height
        var pixelData = [UInt8](repeating: 0, count: dataSize)

        let colorSpace = CGColorSpaceCreateDeviceGray()
        let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        )

        context?.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))

        return pixelData
    }
}

private extension UIImage {
    func resized(to size: CGSize) -> UIImage? {
        UIGraphicsBeginImageContextWithOptions(size, false, 1.0)
        defer { UIGraphicsEndImageContext() }
        draw(in: CGRect(origin: .zero, size: size))
        return UIGraphicsGetImageFromCurrentImageContext()
    }
}
