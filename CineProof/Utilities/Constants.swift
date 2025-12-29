//
//  Constants.swift
//  CineProof
//
//  Core constants and configuration
//

import Foundation
import UIKit

struct Constants {

    // MARK: - API Configuration
    struct API {
        // IMPORTANT: Replace with your actual TMDB API key
        // Get one free at https://www.themoviedb.org/settings/api
        static let tmdbAPIKey = "YOUR_TMDB_API_KEY_HERE"
        static let tmdbBaseURL = "https://api.themoviedb.org/3"
        static let tmdbImageBaseURL = "https://image.tmdb.org/t/p"
        static let posterSize = "w500" // Options: w92, w154, w185, w342, w500, w780, original
    }

    // MARK: - Core Data
    struct CoreData {
        static let containerName = "CineProof"
        static let modelName = "CineProof"
    }

    // MARK: - OCR Configuration
    struct OCR {
        static let minimumTextHeight: Float = 0.01 // Minimum text height as fraction of image
        static let recognitionLevel = "accurate" // "fast" or "accurate"
        static let supportedLanguages = ["en-US"] // Expandable for multi-language
        static let usesLanguageCorrection = true
    }

    // MARK: - Parsing
    struct Parsing {
        // Serial number patterns (case-insensitive)
        static let serialKeywords = [
            "serial", "order", "transaction", "txn", "booking",
            "confirmation", "ticket #", "ticket#", "ref", "reference",
            "票號", "订单", "confirmation code", "barcode"
        ]

        // Cinema brand names (helps identify cinema field)
        static let cinemaBrands = [
            "amc", "regal", "cinemark", "alamo", "showcase",
            "odeon", "vue", "cineworld", "picturehouse",
            "cinema", "theatre", "theater", "imax", "dolby"
        ]

        // Date/time patterns
        static let datePatterns = [
            "yyyy-MM-dd", "MM/dd/yyyy", "dd/MM/yyyy",
            "MMM dd, yyyy", "dd MMM yyyy"
        ]

        static let timePatterns = [
            "HH:mm", "h:mm a", "HH:mm:ss"
        ]
    }

    // MARK: - Dedupe
    struct Dedupe {
        static let showtimeToleranceMinutes = 30 // For fallback dedupe
        static let imageHashAlgorithm = "SHA256"
        static let confidenceThreshold = 0.8
    }

    // MARK: - Image Processing
    struct ImageProcessing {
        static let maxImageSize: CGFloat = 1920 // Max dimension for storage
        static let compressionQuality: CGFloat = 0.8
        static let perspectiveCorrectionConfidence: Float = 0.5
    }

    // MARK: - UI
    struct UI {
        static let cardCornerRadius: CGFloat = 12
        static let defaultPadding: CGFloat = 16
        static let cardAspectRatio: CGFloat = 2/3 // Poster aspect ratio
        static let thumbnailSize = CGSize(width: 120, height: 180)
    }

    // MARK: - Cache
    struct Cache {
        static let imagesCacheName = "poster_images"
        static let maxCacheSize: Int = 100 * 1024 * 1024 // 100 MB
        static let maxCacheAge: TimeInterval = 30 * 24 * 60 * 60 // 30 days
    }
}

// MARK: - App Info
extension Constants {
    static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    static var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}
