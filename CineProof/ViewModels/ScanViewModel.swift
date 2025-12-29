//
//  ScanViewModel.swift
//  CineProof
//
//  View model for scan screen and processing pipeline
//

import Foundation
import SwiftUI
import UIKit

@MainActor
class ScanViewModel: ObservableObject {
    @Published var processingState: ProcessingState = .idle
    @Published var capturedImage: UIImage?
    @Published var ticketData: TicketData?
    @Published var filmMatches: [FilmMatch] = []
    @Published var duplicateResult: DuplicateCheckResult?

    private let ocrService = OCRService.self
    private let tmdbClient = TMDBClient.shared
    private let dedupeService = DedupeService()

    // MARK: - Processing Pipeline

    /// Main processing pipeline
    func processTicketImage(_ image: UIImage) async {
        capturedImage = image

        do {
            // Step 1: Preprocess and OCR
            processingState = .runningOCR
            let ocrText = try await OCRService.recognizeText(in: image)

            // Step 2: Parse fields
            processingState = .parsingFields
            var ticket = TicketParser.parseTicket(from: ocrText)

            // Add image data and hash
            if let imageData = image.jpegData(compressionQuality: 0.8) {
                ticket.ticketImageData = imageData
                ticket.imageHash = ImageHasher.sha256Hash(of: imageData)
            }

            self.ticketData = ticket

            // Step 3: Check for duplicates
            processingState = .checkingDuplicate
            let dupResult = try await dedupeService.checkDuplicate(ticketData: ticket)
            self.duplicateResult = dupResult

            if dupResult.isDuplicate {
                // Show duplicate error
                processingState = .error(.duplicateTicket(existingCardID: dupResult.existingCard?.id ?? UUID()))
                return
            }

            // Step 4: Film lookup (if title available)
            if let filmTitle = ticket.filmTitleOCR, !filmTitle.isEmpty {
                processingState = .identifyingFilm

                let releaseYear = ticket.showtime.map { Calendar.current.component(.year, from: $0) }
                let matches = try await tmdbClient.searchFilm(query: filmTitle, releaseYear: releaseYear)

                self.filmMatches = Array(matches.prefix(5)) // Top 5 matches

                // Fetch poster for top match if available
                if let topMatch = matches.first {
                    processingState = .fetchingPoster
                    _ = try? await tmdbClient.downloadPoster(from: topMatch)
                }
            }

            // Complete
            processingState = .complete(ticket, filmMatches)

        } catch let error as ProcessingError {
            processingState = .error(error)
        } catch {
            processingState = .error(.unknown(error.localizedDescription))
        }
    }

    /// Fast preview OCR for camera (optional)
    func previewOCR(_ image: UIImage) async -> String {
        do {
            return try await OCRService.fastRecognizeText(in: image)
        } catch {
            return ""
        }
    }

    // MARK: - Image Capture

    func handleImageCaptured(_ image: UIImage) {
        Task {
            await processTicketImage(image)
        }
    }

    // MARK: - Reset

    func reset() {
        processingState = .idle
        capturedImage = nil
        ticketData = nil
        filmMatches = []
        duplicateResult = nil
    }

    // MARK: - Duplicate Handling

    func viewExistingCard() -> WatchedCard? {
        return duplicateResult?.existingCard
    }

    func canOverrideDuplicate() -> Bool {
        // Allow override for low-confidence duplicates
        guard let dupResult = duplicateResult else { return true }
        return dupResult.existingCard?.dedupeConfidenceEnum != .high
    }
}
