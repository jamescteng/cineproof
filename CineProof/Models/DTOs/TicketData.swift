//
//  TicketData.swift
//  CineProof
//
//  Data transfer objects for ticket processing
//

import Foundation
import UIKit

// MARK: - TicketData
/// Raw data extracted from a ticket scan
struct TicketData: Codable {
    var filmTitleOCR: String?
    var cinemaName: String?
    var showtime: Date?
    var seat: String?
    var auditorium: String?
    var ticketSerialRaw: String?
    var ticketSerialNormalized: String?
    var rawOCRText: String
    var ticketImageData: Data?
    var imageHash: String?
    var scanDate: Date
    var confidence: DedupeConfidence

    init(rawOCRText: String,
         ticketImageData: Data? = nil,
         imageHash: String? = nil) {
        self.rawOCRText = rawOCRText
        self.ticketImageData = ticketImageData
        self.imageHash = imageHash
        self.scanDate = Date()
        self.confidence = .low
    }
}

// MARK: - DedupeConfidence
enum DedupeConfidence: String, Codable {
    case high   // Has serial number
    case medium // Has image hash + film + showtime
    case low    // Limited data
}

// MARK: - FilmMatch
/// A potential film match from the database
struct FilmMatch: Identifiable, Codable {
    let id: Int
    let title: String
    let releaseYear: Int?
    let posterPath: String?
    let overview: String?
    let popularity: Double?
    let matchScore: Double // Custom score for ranking matches

    var posterURL: URL? {
        guard let posterPath = posterPath else { return nil }
        return URL(string: "\(Constants.API.tmdbImageBaseURL)/\(Constants.API.posterSize)\(posterPath)")
    }
}

// MARK: - ProcessingState
/// State of the ticket processing pipeline
enum ProcessingState: Equatable {
    case idle
    case capturingImage
    case preprocessingImage
    case runningOCR
    case parsingFields
    case identifyingFilm
    case fetchingPoster
    case checkingDuplicate
    case complete(TicketData, [FilmMatch])
    case error(ProcessingError)

    var isProcessing: Bool {
        switch self {
        case .idle, .capturingImage, .complete, .error:
            return false
        default:
            return true
        }
    }

    var displayMessage: String {
        switch self {
        case .idle:
            return "Ready to scan"
        case .capturingImage:
            return "Capturing image..."
        case .preprocessingImage:
            return "Enhancing image..."
        case .runningOCR:
            return "Reading text..."
        case .parsingFields:
            return "Extracting ticket info..."
        case .identifyingFilm:
            return "Identifying film..."
        case .fetchingPoster:
            return "Fetching poster..."
        case .checkingDuplicate:
            return "Checking for duplicates..."
        case .complete:
            return "Complete"
        case .error(let error):
            return error.displayMessage
        }
    }
}

// MARK: - ProcessingError
enum ProcessingError: Error, Equatable {
    case cameraAccessDenied
    case imageCaptureFailed
    case ocrFailed
    case noTextDetected
    case parsingFailed
    case filmLookupFailed
    case networkError(String)
    case duplicateTicket(existingCardID: UUID)
    case saveFailed
    case unknown(String)

    var displayMessage: String {
        switch self {
        case .cameraAccessDenied:
            return "Camera access denied. Please enable in Settings."
        case .imageCaptureFailed:
            return "Failed to capture image. Please try again."
        case .ocrFailed:
            return "Failed to read text from ticket. Please try again with better lighting."
        case .noTextDetected:
            return "No text detected. Please ensure ticket is clearly visible."
        case .parsingFailed:
            return "Could not extract ticket information. You can edit manually."
        case .filmLookupFailed:
            return "Film lookup failed. You can enter details manually."
        case .networkError(let message):
            return "Network error: \(message)"
        case .duplicateTicket:
            return "This ticket has already been scanned."
        case .saveFailed:
            return "Failed to save card. Please try again."
        case .unknown(let message):
            return "Error: \(message)"
        }
    }

    static func == (lhs: ProcessingError, rhs: ProcessingError) -> Bool {
        switch (lhs, rhs) {
        case (.cameraAccessDenied, .cameraAccessDenied),
             (.imageCaptureFailed, .imageCaptureFailed),
             (.ocrFailed, .ocrFailed),
             (.noTextDetected, .noTextDetected),
             (.parsingFailed, .parsingFailed),
             (.filmLookupFailed, .filmLookupFailed),
             (.saveFailed, .saveFailed):
            return true
        case (.networkError(let a), .networkError(let b)):
            return a == b
        case (.duplicateTicket(let a), .duplicateTicket(let b)):
            return a == b
        case (.unknown(let a), .unknown(let b)):
            return a == b
        default:
            return false
        }
    }
}

// MARK: - DuplicateCheckResult
struct DuplicateCheckResult {
    let isDuplicate: Bool
    let existingCard: WatchedCard?
    let matchReason: String?

    static var notDuplicate: DuplicateCheckResult {
        DuplicateCheckResult(isDuplicate: false, existingCard: nil, matchReason: nil)
    }
}
