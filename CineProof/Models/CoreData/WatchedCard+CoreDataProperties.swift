//
//  WatchedCard+CoreDataProperties.swift
//  CineProof
//
//  Core Data properties for WatchedCard
//

import Foundation
import CoreData

extension WatchedCard {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<WatchedCard> {
        return NSFetchRequest<WatchedCard>(entityName: "WatchedCard")
    }

    // MARK: - Core Properties
    @NSManaged public var id: UUID?
    @NSManaged public var filmProvider: String?
    @NSManaged public var filmProviderID: String?
    @NSManaged public var filmTitleCanonical: String?
    @NSManaged public var filmTitleOCR: String?
    @NSManaged public var releaseYear: Int32
    @NSManaged public var cinemaName: String?
    @NSManaged public var showtimeISO: String?
    @NSManaged public var seat: String?
    @NSManaged public var auditorium: String?
    @NSManaged public var ticketSerialNormalized: String?
    @NSManaged public var ticketSerialRaw: String?
    @NSManaged public var rawOCRText: String?
    @NSManaged public var ticketImagePath: String?
    @NSManaged public var posterImagePath: String?
    @NSManaged public var scanDateISO: String?
    @NSManaged public var imageHash: String?
    @NSManaged public var dedupeConfidence: String?
}

extension WatchedCard {
    static var defaultSortDescriptors: [NSSortDescriptor] {
        return [NSSortDescriptor(keyPath: \WatchedCard.scanDateISO, ascending: false)]
    }

    static var sortByShowtime: [NSSortDescriptor] {
        return [NSSortDescriptor(keyPath: \WatchedCard.showtimeISO, ascending: false)]
    }

    static var sortByTitle: [NSSortDescriptor] {
        return [NSSortDescriptor(keyPath: \WatchedCard.filmTitleCanonical, ascending: true)]
    }
}
