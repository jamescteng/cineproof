//
//  MockData.swift
//  CineProofTests
//
//  Mock data for testing
//

import Foundation
import UIKit
@testable import CineProof

struct MockData {

    // MARK: - Sample OCR Texts

    static let completeTicketOCR = """
    AMC THEATRES
    THE DARK KNIGHT
    July 18, 2024 7:30 PM
    Screen 5
    Seat: A12
    Order: TKT123456789
    """

    static let minimalTicketOCR = """
    Local Cinema
    Unknown Movie
    """

    static let ticketWithDateOCR = """
    Regal Cinemas
    INCEPTION
    2024-07-20 19:45
    Hall 3
    Booking: REGAL987654
    """

    static let ticketNoSerialOCR = """
    Showcase Cinema
    THE MATRIX
    August 1, 2024 8:00 PM
    Screen 2
    Seat: B15
    """

    // MARK: - Sample Ticket Data

    static func sampleTicketData(withSerial: Bool = true) -> TicketData {
        var ticket = TicketData(rawOCRText: completeTicketOCR)
        ticket.filmTitleOCR = "The Dark Knight"
        ticket.cinemaName = "AMC Theatres"
        ticket.showtime = Date()
        ticket.seat = "A12"
        ticket.auditorium = "5"

        if withSerial {
            ticket.ticketSerialRaw = "TKT123456789"
            ticket.ticketSerialNormalized = "TKT123456789"
            ticket.confidence = .high
        } else {
            ticket.confidence = .medium
        }

        return ticket
    }

    static func sampleTicketData2() -> TicketData {
        var ticket = TicketData(rawOCRText: ticketWithDateOCR)
        ticket.filmTitleOCR = "Inception"
        ticket.cinemaName = "Regal Cinemas"
        ticket.showtime = Date()
        ticket.auditorium = "3"
        ticket.ticketSerialRaw = "REGAL987654"
        ticket.ticketSerialNormalized = "REGAL987654"
        ticket.confidence = .high

        return ticket
    }

    // MARK: - Sample Film Matches

    static let sampleFilmMatches: [FilmMatch] = [
        FilmMatch(
            id: 155,
            title: "The Dark Knight",
            releaseYear: 2008,
            posterPath: "/qJ2tW6WMUDux911r6m7haRef0WH.jpg",
            overview: "Batman raises the stakes in his war on crime.",
            popularity: 127.5,
            matchScore: 0.95
        ),
        FilmMatch(
            id: 268,
            title: "Batman Begins",
            releaseYear: 2005,
            posterPath: "/1P3ZyEq02wcTMd3iE4ebtLvncvH.jpg",
            overview: "Driven by tragedy, billionaire Bruce Wayne dedicates his life to uncovering and defeating the corruption that plagues his home, Gotham City.",
            popularity: 98.3,
            matchScore: 0.45
        )
    ]

    // MARK: - Sample Images

    static func sampleTicketImage() -> UIImage {
        // Create a simple test image
        let size = CGSize(width: 400, height: 200)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            // Background
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            // Draw some text-like rectangles
            UIColor.black.setFill()
            context.fill(CGRect(x: 20, y: 20, width: 150, height: 20))
            context.fill(CGRect(x: 20, y: 50, width: 200, height: 20))
            context.fill(CGRect(x: 20, y: 80, width: 100, height: 15))
        }
    }

    static func samplePosterImage() -> UIImage {
        // Create a simple poster-like image
        let size = CGSize(width: 300, height: 450)
        let renderer = UIGraphicsImageRenderer(size: size)

        return renderer.image { context in
            // Gradient background
            UIColor.systemBlue.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            // Title area
            UIColor.white.withAlphaComponent(0.3).setFill()
            context.fill(CGRect(x: 0, y: size.height - 100, width: size.width, height: 100))
        }
    }

    // MARK: - Sample Dates

    static let sampleShowtime: Date = {
        var components = DateComponents()
        components.year = 2024
        components.month = 7
        components.day = 18
        components.hour = 19
        components.minute = 30
        return Calendar.current.date(from: components) ?? Date()
    }()

    static let sampleShowtime2: Date = {
        var components = DateComponents()
        components.year = 2024
        components.month = 7
        components.day = 20
        components.hour = 20
        components.minute = 0
        return Calendar.current.date(from: components) ?? Date()
    }()
}
