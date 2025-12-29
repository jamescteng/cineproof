//
//  DedupeService.swift
//  CineProof
//
//  Duplicate detection service
//

import Foundation
import UIKit

class DedupeService {
    private let coreDataManager: CoreDataManager

    init(coreDataManager: CoreDataManager = .shared) {
        self.coreDataManager = coreDataManager
    }

    // MARK: - Main Dedupe Check

    /// Check if ticket is a duplicate
    func checkDuplicate(ticketData: TicketData) async throws -> DuplicateCheckResult {
        // Strategy 1: Serial Number (Primary - Highest Confidence)
        if let serialNormalized = ticketData.ticketSerialNormalized {
            if let existingCard = try coreDataManager.findCard(bySerialNumber: serialNormalized) {
                return DuplicateCheckResult(
                    isDuplicate: true,
                    existingCard: existingCard,
                    matchReason: "Same ticket serial number: \(serialNormalized)"
                )
            }
        }

        // Strategy 2: Image Hash + Film + Showtime (Fallback - Medium Confidence)
        if let imageHash = ticketData.imageHash,
           let title = ticketData.filmTitleOCR,
           let showtime = ticketData.showtime {

            // Check image hash matches
            let hashMatches = try coreDataManager.findCards(byImageHash: imageHash)

            if !hashMatches.isEmpty {
                // Image hash matches - this is very likely a duplicate
                return DuplicateCheckResult(
                    isDuplicate: true,
                    existingCard: hashMatches.first,
                    matchReason: "Same ticket image (image hash match)"
                )
            }

            // Check film title + showtime within tolerance
            let titleShowtimeMatches = try coreDataManager.findCards(
                byTitle: title,
                showtime: showtime,
                tolerance: Constants.Dedupe.showtimeToleranceMinutes
            )

            if !titleShowtimeMatches.isEmpty {
                // Found matching film + showtime, but different image
                // This could be:
                // 1. Same person scanning same ticket twice (likely duplicate)
                // 2. Different person at same showing (not duplicate)
                // We lean towards duplicate but with lower confidence

                return DuplicateCheckResult(
                    isDuplicate: true,
                    existingCard: titleShowtimeMatches.first,
                    matchReason: "Similar film and showtime (possible duplicate)"
                )
            }
        }

        // Strategy 3: Film + Cinema + Showtime (Low Confidence)
        if let title = ticketData.filmTitleOCR,
           let cinema = ticketData.cinemaName,
           let showtime = ticketData.showtime {

            let matches = try findMatchingCards(
                title: title,
                cinema: cinema,
                showtime: showtime
            )

            if !matches.isEmpty {
                // Found similar entry, but less confident
                // Don't block, but warn user
                return DuplicateCheckResult(
                    isDuplicate: false, // Don't block
                    existingCard: matches.first,
                    matchReason: "Warning: Similar entry found (same film, cinema, and time)"
                )
            }
        }

        // No duplicates found
        return .notDuplicate
    }

    // MARK: - Advanced Matching

    /// Find cards with matching title, cinema, and showtime
    private func findMatchingCards(title: String, cinema: String, showtime: Date) throws -> [WatchedCard] {
        // Get all cards for this film
        let allCards = try coreDataManager.fetchAllCards()

        return allCards.filter { card in
            // Match film title (fuzzy)
            let titleMatch = matchesTitle(card: card, query: title)

            // Match cinema (fuzzy)
            let cinemaMatch = card.cinemaName?.lowercased().contains(cinema.lowercased()) ?? false

            // Match showtime (within tolerance)
            let showtimeMatch = card.showtimeDate?.isWithinTolerance(
                of: showtime,
                minutes: Constants.Dedupe.showtimeToleranceMinutes
            ) ?? false

            return titleMatch && cinemaMatch && showtimeMatch
        }
    }

    private func matchesTitle(card: WatchedCard, query: String) -> Bool {
        let queryLower = query.lowercased()

        if let canonical = card.filmTitleCanonical?.lowercased(),
           canonical.contains(queryLower) || queryLower.contains(canonical) {
            return true
        }

        if let ocr = card.filmTitleOCR?.lowercased(),
           ocr.contains(queryLower) || queryLower.contains(ocr) {
            return true
        }

        return false
    }

    // MARK: - Duplicate Resolution

    /// Handle duplicate ticket - user wants to save anyway
    func saveDuplicateAnyway(_ ticketData: TicketData, selectedFilm: FilmMatch?) throws -> WatchedCard {
        // Create new card even though it's a duplicate
        // User has explicitly chosen to save
        let card = coreDataManager.createCard(from: ticketData)

        if let film = selectedFilm {
            card.updateWithFilmMatch(film)
        }

        try coreDataManager.save()
        return card
    }

    // MARK: - Similarity Scoring

    /// Calculate similarity score between ticket data and existing card
    func calculateSimilarityScore(ticketData: TicketData, card: WatchedCard) -> Double {
        var score = 0.0
        var maxScore = 0.0

        // Serial number match (highest weight)
        maxScore += 50
        if let ticketSerial = ticketData.ticketSerialNormalized,
           let cardSerial = card.ticketSerialNormalized,
           ticketSerial == cardSerial {
            score += 50
        }

        // Image hash match (very high weight)
        maxScore += 30
        if let ticketHash = ticketData.imageHash,
           let cardHash = card.imageHash,
           ticketHash == cardHash {
            score += 30
        }

        // Film title match (medium weight)
        maxScore += 10
        if let ticketTitle = ticketData.filmTitleOCR,
           matchesTitle(card: card, query: ticketTitle) {
            score += 10
        }

        // Cinema match (low weight)
        maxScore += 5
        if let ticketCinema = ticketData.cinemaName,
           let cardCinema = card.cinemaName,
           ticketCinema.lowercased() == cardCinema.lowercased() {
            score += 5
        }

        // Showtime match (medium weight)
        maxScore += 5
        if let ticketShowtime = ticketData.showtime,
           let cardShowtime = card.showtimeDate,
           ticketShowtime.isWithinTolerance(of: cardShowtime, minutes: Constants.Dedupe.showtimeToleranceMinutes) {
            score += 5
        }

        return maxScore > 0 ? score / maxScore : 0
    }

    // MARK: - Statistics

    /// Get duplicate detection statistics
    func getDedupeStats() throws -> DedupeStats {
        let allCards = try coreDataManager.fetchAllCards()

        let highConfidence = allCards.filter { $0.dedupeConfidenceEnum == .high }.count
        let mediumConfidence = allCards.filter { $0.dedupeConfidenceEnum == .medium }.count
        let lowConfidence = allCards.filter { $0.dedupeConfidenceEnum == .low }.count

        let withSerial = allCards.filter { $0.ticketSerialNormalized != nil }.count
        let withImageHash = allCards.filter { $0.imageHash != nil }.count

        return DedupeStats(
            totalCards: allCards.count,
            highConfidence: highConfidence,
            mediumConfidence: mediumConfidence,
            lowConfidence: lowConfidence,
            withSerialNumber: withSerial,
            withImageHash: withImageHash
        )
    }
}

// MARK: - DedupeStats
struct DedupeStats {
    let totalCards: Int
    let highConfidence: Int
    let mediumConfidence: Int
    let lowConfidence: Int
    let withSerialNumber: Int
    let withImageHash: Int

    var serialNumberCoverage: Double {
        guard totalCards > 0 else { return 0 }
        return Double(withSerialNumber) / Double(totalCards)
    }

    var imageHashCoverage: Double {
        guard totalCards > 0 else { return 0 }
        return Double(withImageHash) / Double(totalCards)
    }
}
