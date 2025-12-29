//
//  HomeViewModel.swift
//  CineProof
//
//  View model for home/collection screen
//

import Foundation
import SwiftUI
import Combine

@MainActor
class HomeViewModel: ObservableObject {
    @Published var cards: [WatchedCard] = []
    @Published var searchQuery: String = ""
    @Published var isLoading: Bool = false
    @Published var error: String?
    @Published var showingDeleteAlert: Bool = false
    @Published var cardToDelete: WatchedCard?

    private let coreDataManager: CoreDataManager
    private var cancellables = Set<AnyCancellable>()

    init(coreDataManager: CoreDataManager = .shared) {
        self.coreDataManager = coreDataManager

        // Setup search debouncing
        $searchQuery
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.performSearch()
            }
            .store(in: &cancellables)
    }

    // MARK: - Data Loading

    func loadCards() {
        isLoading = true
        error = nil

        Task {
            do {
                let fetchedCards = try coreDataManager.fetchAllCards()
                self.cards = fetchedCards
                self.isLoading = false
            } catch {
                self.error = "Failed to load cards: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }

    func performSearch() {
        guard !searchQuery.isEmpty else {
            loadCards()
            return
        }

        isLoading = true
        error = nil

        Task {
            do {
                let results = try coreDataManager.searchCards(query: searchQuery)
                self.cards = results
                self.isLoading = false
            } catch {
                self.error = "Search failed: \(error.localizedDescription)"
                self.isLoading = false
            }
        }
    }

    // MARK: - Card Management

    func deleteCard(_ card: WatchedCard) {
        Task {
            do {
                try coreDataManager.deleteCard(card)
                loadCards() // Refresh
            } catch {
                self.error = "Failed to delete card: \(error.localizedDescription)"
            }
        }
    }

    func confirmDelete(_ card: WatchedCard) {
        cardToDelete = card
        showingDeleteAlert = true
    }

    func deleteAllCards() {
        Task {
            do {
                try coreDataManager.deleteAllCards()
                loadCards()
            } catch {
                self.error = "Failed to delete all cards: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Statistics

    func getCardCount() -> Int {
        return cards.count
    }

    func getUniqueFilmsCount() -> Int {
        let uniqueTitles = Set(cards.compactMap { $0.filmTitleCanonical ?? $0.filmTitleOCR })
        return uniqueTitles.count
    }

    func getCinemasCount() -> Int {
        let uniqueCinemas = Set(cards.compactMap { $0.cinemaName })
        return uniqueCinemas.count
    }
}
