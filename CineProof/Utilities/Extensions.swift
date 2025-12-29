//
//  Extensions.swift
//  CineProof
//
//  Utility extensions
//

import Foundation
import UIKit
import SwiftUI

// MARK: - String Extensions
extension String {
    /// Normalize string for comparison (trim, lowercase, remove extra spaces)
    func normalized() -> String {
        return self.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }

    /// Extract numbers from string
    func extractNumbers() -> String {
        return self.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
    }

    /// Check if string contains any of the keywords (case-insensitive)
    func containsAny(of keywords: [String]) -> Bool {
        let lowercased = self.lowercased()
        return keywords.contains { lowercased.contains($0.lowercased()) }
    }
}

// MARK: - Date Extensions
extension Date {
    /// Format date as ISO string
    var iso8601String: String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: self)
    }

    /// Create date from ISO string
    static func from(iso8601: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: iso8601)
    }

    /// Check if two dates are within tolerance
    func isWithinTolerance(of otherDate: Date, minutes: Int) -> Bool {
        let difference = abs(self.timeIntervalSince(otherDate))
        return difference <= TimeInterval(minutes * 60)
    }
}

// MARK: - UIImage Extensions
extension UIImage {
    /// Resize image to fit within max dimension
    func resized(maxDimension: CGFloat) -> UIImage {
        let ratio = min(maxDimension / size.width, maxDimension / size.height)
        if ratio >= 1 { return self }

        let newSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// Convert to JPEG data with compression
    func jpegData(compressionQuality: CGFloat = 0.8) -> Data? {
        return self.jpegData(compressionQuality: compressionQuality)
    }

    /// Correct image orientation
    func fixedOrientation() -> UIImage {
        if imageOrientation == .up { return self }

        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let normalizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return normalizedImage ?? self
    }

    /// Apply perspective correction using detected rectangle
    func perspectiveCorrected(rect: VNRectangleObservation) -> UIImage? {
        guard let cgImage = self.cgImage else { return nil }

        let topLeft = rect.topLeft.scaled(to: size)
        let topRight = rect.topRight.scaled(to: size)
        let bottomLeft = rect.bottomLeft.scaled(to: size)
        let bottomRight = rect.bottomRight.scaled(to: size)

        // Calculate output size
        let widthTop = topLeft.distance(to: topRight)
        let widthBottom = bottomLeft.distance(to: bottomRight)
        let heightLeft = topLeft.distance(to: bottomLeft)
        let heightRight = topRight.distance(to: bottomRight)

        let outputWidth = max(widthTop, widthBottom)
        let outputHeight = max(heightLeft, heightRight)
        let outputSize = CGSize(width: outputWidth, height: outputHeight)

        // Create perspective transform
        let perspectiveCorrection = CIFilter(name: "CIPerspectiveCorrection")
        perspectiveCorrection?.setValue(CIVector(cgPoint: topLeft), forKey: "inputTopLeft")
        perspectiveCorrection?.setValue(CIVector(cgPoint: topRight), forKey: "inputTopRight")
        perspectiveCorrection?.setValue(CIVector(cgPoint: bottomLeft), forKey: "inputBottomLeft")
        perspectiveCorrection?.setValue(CIVector(cgPoint: bottomRight), forKey: "inputBottomRight")
        perspectiveCorrection?.setValue(CIImage(cgImage: cgImage), forKey: kCIInputImageKey)

        guard let outputImage = perspectiveCorrection?.outputImage else { return nil }

        let context = CIContext()
        guard let correctedCGImage = context.createCGImage(outputImage, from: outputImage.extent) else {
            return nil
        }

        return UIImage(cgImage: correctedCGImage)
    }
}

// MARK: - CGPoint Extensions
extension CGPoint {
    /// Scale point from normalized coordinates to image size
    func scaled(to size: CGSize) -> CGPoint {
        return CGPoint(x: self.x * size.width, y: (1 - self.y) * size.height)
    }

    /// Calculate distance to another point
    func distance(to point: CGPoint) -> CGFloat {
        return sqrt(pow(point.x - x, 2) + pow(point.y - y, 2))
    }
}

// MARK: - VNRectangleObservation Extensions
import Vision

extension VNRectangleObservation {
    /// Get confidence score
    var confidenceScore: Float {
        return confidence
    }
}

// MARK: - View Extensions
extension View {
    /// Conditionally apply a modifier
    @ViewBuilder
    func `if`<Transform: View>(_ condition: Bool, transform: (Self) -> Transform) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

// MARK: - Color Extensions
extension Color {
    static let primaryAccent = Color("AccentColor")
    static let cardBackground = Color(.systemBackground)
    static let secondaryBackground = Color(.secondarySystemBackground)
}

// MARK: - FileManager Extensions
extension FileManager {
    /// Get documents directory URL
    static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    /// Get caches directory URL
    static var cachesDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }
}
