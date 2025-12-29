//
//  WatchedCard+CoreDataClass.swift
//  CineProof
//
//  Core Data managed object class for WatchedCard
//

import Foundation
import CoreData
import UIKit

@objc(WatchedCard)
public class WatchedCard: NSManagedObject, Identifiable {

    // MARK: - Computed Properties

    public var posterImage: UIImage? {
        get {
            guard let path = posterImagePath else { return nil }
            let url = FileManager.documentsDirectory.appendingPathComponent(path)
            guard let data = try? Data(contentsOf: url) else { return nil }
            return UIImage(data: data)
        }
        set {
            guard let image = newValue else {
                posterImagePath = nil
                return
            }

            // Save image to documents directory
            let filename = "poster_\(id?.uuidString ?? UUID().uuidString).jpg"
            let url = FileManager.documentsDirectory.appendingPathComponent(filename)

            if let data = image.jpegData(compressionQuality: Constants.ImageProcessing.compressionQuality) {
                try? data.write(to: url)
                posterImagePath = filename
            }
        }
    }

    public var ticketImage: UIImage? {
        get {
            guard let path = ticketImagePath else { return nil }
            let url = FileManager.documentsDirectory.appendingPathComponent(path)
            guard let data = try? Data(contentsOf: url) else { return nil }
            return UIImage(data: data)
        }
        set {
            guard let image = newValue else {
                ticketImagePath = nil
                return
            }

            // Save image to documents directory
            let filename = "ticket_\(id?.uuidString ?? UUID().uuidString).jpg"
            let url = FileManager.documentsDirectory.appendingPathComponent(filename)

            let resized = image.resized(maxDimension: Constants.ImageProcessing.maxImageSize)
            if let data = resized.jpegData(compressionQuality: Constants.ImageProcessing.compressionQuality) {
                try? data.write(to: url)
                ticketImagePath = filename
            }
        }
    }

    public var showtimeDate: Date? {
        get {
            guard let iso = showtimeISO else { return nil }
            return Date.from(iso8601: iso)
        }
        set {
            showtimeISO = newValue?.iso8601String
        }
    }

    public var scanDateValue: Date? {
        get {
            guard let iso = scanDateISO else { return nil }
            return Date.from(iso8601: iso)
        }
        set {
            scanDateISO = newValue?.iso8601String
        }
    }

    public var dedupeConfidenceEnum: DedupeConfidence {
        get {
            return DedupeConfidence(rawValue: dedupeConfidence ?? "low") ?? .low
        }
        set {
            dedupeConfidence = newValue.rawValue
        }
    }

    // MARK: - Convenience Initializers

    convenience init(context: NSManagedObjectContext, ticketData: TicketData) {
        self.init(context: context)

        self.id = UUID()
        self.filmTitleOCR = ticketData.filmTitleOCR
        self.cinemaName = ticketData.cinemaName
        self.seat = ticketData.seat
        self.auditorium = ticketData.auditorium
        self.ticketSerialRaw = ticketData.ticketSerialRaw
        self.ticketSerialNormalized = ticketData.ticketSerialNormalized
        self.rawOCRText = ticketData.rawOCRText
        self.imageHash = ticketData.imageHash
        self.dedupeConfidenceEnum = ticketData.confidence
        self.showtimeDate = ticketData.showtime
        self.scanDateValue = ticketData.scanDate

        // Set ticket image if available
        if let imageData = ticketData.ticketImageData,
           let image = UIImage(data: imageData) {
            self.ticketImage = image
        }
    }

    // MARK: - Helper Methods

    /// Update card with film match information
    func updateWithFilmMatch(_ match: FilmMatch) {
        self.filmProvider = "tmdb"
        self.filmProviderID = String(match.id)
        self.filmTitleCanonical = match.title
        self.releaseYear = Int32(match.releaseYear ?? 0)
    }

    /// Delete associated image files
    func deleteImageFiles() {
        if let posterPath = posterImagePath {
            let url = FileManager.documentsDirectory.appendingPathComponent(posterPath)
            try? FileManager.default.removeItem(at: url)
        }

        if let ticketPath = ticketImagePath {
            let url = FileManager.documentsDirectory.appendingPathComponent(ticketPath)
            try? FileManager.default.removeItem(at: url)
        }
    }

    /// Format showtime for display
    func formattedShowtime() -> String? {
        guard let date = showtimeDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    /// Format scan date for display
    func formattedScanDate() -> String {
        guard let date = scanDateValue else { return "Unknown" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
