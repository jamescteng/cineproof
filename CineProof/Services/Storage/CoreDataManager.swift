//
//  CoreDataManager.swift
//  CineProof
//
//  Core Data stack manager
//

import Foundation
import CoreData

class CoreDataManager: ObservableObject {
    static let shared = CoreDataManager()

    let container: NSPersistentContainer

    private init() {
        container = NSPersistentContainer(name: Constants.CoreData.containerName)

        container.loadPersistentStores { description, error in
            if let error = error {
                fatalError("Core Data failed to load: \(error.localizedDescription)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    var viewContext: NSManagedObjectContext {
        return container.viewContext
    }

    // MARK: - CRUD Operations

    /// Save context if there are changes
    func save() throws {
        let context = container.viewContext
        if context.hasChanges {
            try context.save()
        }
    }

    /// Create a new WatchedCard
    func createCard(from ticketData: TicketData) -> WatchedCard {
        let card = WatchedCard(context: viewContext, ticketData: ticketData)
        return card
    }

    /// Fetch all cards
    func fetchAllCards() throws -> [WatchedCard] {
        let request = WatchedCard.fetchRequest()
        request.sortDescriptors = WatchedCard.defaultSortDescriptors
        return try viewContext.fetch(request)
    }

    /// Fetch cards matching search query
    func searchCards(query: String) throws -> [WatchedCard] {
        let request = WatchedCard.fetchRequest()
        request.sortDescriptors = WatchedCard.defaultSortDescriptors

        let titlePredicate = NSPredicate(format: "filmTitleCanonical CONTAINS[cd] %@ OR filmTitleOCR CONTAINS[cd] %@", query, query)
        let cinemaPredicate = NSPredicate(format: "cinemaName CONTAINS[cd] %@", query)
        request.predicate = NSCompoundPredicate(orPredicateWithSubpredicates: [titlePredicate, cinemaPredicate])

        return try viewContext.fetch(request)
    }

    /// Find card by serial number
    func findCard(bySerialNumber serial: String) throws -> WatchedCard? {
        let request = WatchedCard.fetchRequest()
        request.predicate = NSPredicate(format: "ticketSerialNormalized == %@", serial)
        request.fetchLimit = 1
        return try viewContext.fetch(request).first
    }

    /// Find cards by image hash
    func findCards(byImageHash hash: String) throws -> [WatchedCard] {
        let request = WatchedCard.fetchRequest()
        request.predicate = NSPredicate(format: "imageHash == %@", hash)
        return try viewContext.fetch(request)
    }

    /// Find cards by film title and showtime (fuzzy match)
    func findCards(byTitle title: String, showtime: Date, tolerance: Int = 30) throws -> [WatchedCard] {
        let request = WatchedCard.fetchRequest()

        // Create date range for tolerance
        let startDate = showtime.addingTimeInterval(-TimeInterval(tolerance * 60))
        let endDate = showtime.addingTimeInterval(TimeInterval(tolerance * 60))

        let titlePredicate = NSPredicate(format: "filmTitleCanonical CONTAINS[cd] %@ OR filmTitleOCR CONTAINS[cd] %@", title, title)
        let datePredicate = NSPredicate(format: "showtimeISO >= %@ AND showtimeISO <= %@",
                                       startDate.iso8601String as CVarArg,
                                       endDate.iso8601String as CVarArg)

        request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [titlePredicate, datePredicate])

        return try viewContext.fetch(request)
    }

    /// Delete a card
    func deleteCard(_ card: WatchedCard) throws {
        card.deleteImageFiles()
        viewContext.delete(card)
        try save()
    }

    /// Delete all cards
    func deleteAllCards() throws {
        let request = WatchedCard.fetchRequest()
        let cards = try viewContext.fetch(request)

        for card in cards {
            card.deleteImageFiles()
            viewContext.delete(card)
        }

        try save()
    }

    /// Get total card count
    func getCardCount() throws -> Int {
        let request = WatchedCard.fetchRequest()
        return try viewContext.count(for: request)
    }
}
