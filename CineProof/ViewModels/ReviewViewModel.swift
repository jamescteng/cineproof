//
//  ReviewViewModel.swift
//  CineProof
//
//  View model for review and confirm screen
//

import Foundation
import SwiftUI
import UIKit

@MainActor
class ReviewViewModel: ObservableObject {
    @Published var ticketData: TicketData
    @Published var filmMatches: [FilmMatch]
    @Published var selectedFilm: FilmMatch?
    @Published var posterImage: UIImage?
    @Published var isSaving: Bool = false
    @Published var saveError: String?
    @Published var savedCard: WatchedCard?

    // Editable fields
    @Published var editableTitle: String
    @Published var editableCinema: String
    @Published var editableShowtime: Date
    @Published var editableSeat: String
    @Published var editableSerial: String

    private let coreDataManager: CoreDataManager
    private let tmdbClient: TMDBClient.shared
    private let imageCache = ImageCache.shared

    init(ticketData: TicketData,
         filmMatches: [FilmMatch],
         coreDataManager: CoreDataManager = .shared) {
        self.ticketData = ticketData
        self.filmMatches = filmMatches
        self.coreDataManager = coreDataManager
        self.selectedFilm = filmMatches.first

        // Initialize editable fields
        self.editableTitle = ticketData.filmTitleOCR ?? ""
        self.editableCinema = ticketData.cinemaName ?? ""
        self.editableShowtime = ticketData.showtime ?? Date()
        self.editableSeat = ticketData.seat ?? ""
        self.editableSerial = ticketData.ticketSerialRaw ?? ""

        // Load poster for selected film
        if let film = filmMatches.first {
            loadPoster(for: film)
        }
    }

    // MARK: - Film Selection

    func selectFilm(_ film: FilmMatch) {
        selectedFilm = film
        editableTitle = film.title
        loadPoster(for: film)
    }

    func loadPoster(for film: FilmMatch) {
        // Check cache first
        if let cached = imageCache.retrieveTMDBPoster(filmID: film.id) {
            self.posterImage = cached
            return
        }

        // Download poster
        Task {
            do {
                let poster = try await TMDBClient.shared.downloadPoster(from: film)
                self.posterImage = poster
                imageCache.cacheTMDBPoster(poster, filmID: film.id)
            } catch {
                print("Failed to load poster: \(error)")
            }
        }
    }

    // MARK: - Re-run Film Search

    func searchFilmManually() async {
        guard !editableTitle.isEmpty else { return }

        do {
            let releaseYear = Calendar.current.component(.year, from: editableShowtime)
            let matches = try await TMDBClient.shared.searchFilm(query: editableTitle, releaseYear: releaseYear)
            self.filmMatches = Array(matches.prefix(5))

            if let topMatch = matches.first {
                selectFilm(topMatch)
            }
        } catch {
            saveError = "Film search failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Save Card

    func saveCard() async -> Bool {
        isSaving = true
        saveError = nil

        do {
            // Update ticket data with edited values
            var updatedData = ticketData
            updatedData.filmTitleOCR = editableTitle
            updatedData.cinemaName = editableCinema
            updatedData.showtime = editableShowtime
            updatedData.seat = editableSeat
            updatedData.ticketSerialRaw = editableSerial
            updatedData.ticketSerialNormalized = editableSerial.isEmpty ? nil : TicketParser.normalizeSerialNumber(editableSerial)

            // Create card
            let card = coreDataManager.createCard(from: updatedData)

            // Add film info if selected
            if let film = selectedFilm {
                card.updateWithFilmMatch(film)
            } else {
                // Manual entry (no film match)
                card.filmTitleCanonical = editableTitle
            }

            // Save poster image if available
            if let poster = posterImage {
                card.posterImage = poster
            }

            // Save to Core Data
            try coreDataManager.save()

            self.savedCard = card
            self.isSaving = false
            return true

        } catch {
            self.saveError = "Failed to save card: \(error.localizedDescription)"
            self.isSaving = false
            return false
        }
    }

    // MARK: - Field Validation

    func canSave() -> Bool {
        return !editableTitle.isEmpty || !editableCinema.isEmpty
    }
}
