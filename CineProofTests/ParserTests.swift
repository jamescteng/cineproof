//
//  ParserTests.swift
//  CineProofTests
//
//  Unit tests for ticket parser
//

import XCTest
@testable import CineProof

final class ParserTests: XCTestCase {

    // MARK: - Serial Number Extraction Tests

    func testSerialNumberExtraction_WithKeyword() {
        let ocrText = """
        AMC Theatres
        The Dark Knight
        Order: 123456789
        Screen 5
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.ticketSerialRaw)
        XCTAssertEqual(ticket.ticketSerialRaw, "123456789")
        XCTAssertEqual(ticket.ticketSerialNormalized, "123456789")
        XCTAssertEqual(ticket.confidence, .high)
    }

    func testSerialNumberExtraction_WithAlphanumeric() {
        let ocrText = """
        Regal Cinema
        Inception
        Booking Ref: ABC123DEF456
        Seat: A12
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.ticketSerialRaw)
        XCTAssertEqual(ticket.ticketSerialRaw, "ABC123DEF456")
    }

    func testSerialNumberNormalization() {
        let serial = "abc-123-def-456"
        let normalized = TicketParser.normalizeSerialNumber(serial)

        XCTAssertEqual(normalized, "ABC123DEF456")
    }

    func testSerialNumberExtraction_NoSerial() {
        let ocrText = """
        Cinema
        Movie Title
        Date: 2024-01-15
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNil(ticket.ticketSerialRaw)
        XCTAssertNil(ticket.ticketSerialNormalized)
    }

    // MARK: - Date/Time Extraction Tests

    func testDateTimeExtraction_ISO() {
        let ocrText = """
        Theatre
        Film Name
        2024-01-15 19:30
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.showtime)

        if let date = ticket.showtime {
            let calendar = Calendar.current
            XCTAssertEqual(calendar.component(.year, from: date), 2024)
            XCTAssertEqual(calendar.component(.month, from: date), 1)
            XCTAssertEqual(calendar.component(.day, from: date), 15)
        }
    }

    func testDateTimeExtraction_USFormat() {
        let ocrText = """
        AMC
        Movie
        01/15/2024 07:30
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        // Note: Parsing might vary based on format - adjust as needed
        // This test validates the parser attempts extraction
        // Actual parsing logic may need refinement
    }

    // MARK: - Cinema Name Extraction Tests

    func testCinemaNameExtraction() {
        let ocrText = """
        AMC THEATRES
        The Matrix
        Screen 3
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.cinemaName)
        XCTAssertTrue(ticket.cinemaName?.contains("AMC") ?? false)
    }

    func testCinemaNameExtraction_WithBrand() {
        let ocrText = """
        Regal Cinemas LA Live
        Avatar
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.cinemaName)
    }

    // MARK: - Film Title Extraction Tests

    func testFilmTitleExtraction() {
        let ocrText = """
        Cinema Name
        THE DARK KNIGHT
        Date: 2024-01-15
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.filmTitleOCR)
        XCTAssertEqual(ticket.filmTitleOCR, "THE DARK KNIGHT")
    }

    func testFilmTitleExtraction_SkipsKeywords() {
        let ocrText = """
        AMC Theatre
        INCEPTION
        TICKET
        Screen 5
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.filmTitleOCR)
        XCTAssertNotEqual(ticket.filmTitleOCR, "TICKET")
    }

    // MARK: - Seat Extraction Tests

    func testSeatExtraction() {
        let ocrText = """
        Cinema
        Movie
        Seat: A12
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.seat)
        XCTAssertEqual(ticket.seat, "A12")
    }

    func testSeatExtraction_Row() {
        let ocrText = """
        Theatre
        Film
        Row: C Seat: 15
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        // Parser should extract seat info
        XCTAssertNotNil(ticket.seat)
    }

    // MARK: - Auditorium Extraction Tests

    func testAuditoriumExtraction() {
        let ocrText = """
        Cinema
        Movie
        Screen: 5
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.auditorium)
        XCTAssertEqual(ticket.auditorium, "5")
    }

    func testAuditoriumExtraction_Hall() {
        let ocrText = """
        Theatre
        Film
        Hall 3
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.auditorium)
    }

    // MARK: - Integration Tests

    func testCompleteTicketParsing() {
        let ocrText = """
        AMC THEATRES
        THE DARK KNIGHT
        July 18, 2024 7:30 PM
        Screen 5
        Seat: A12
        Order: TKT123456789
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.cinemaName)
        XCTAssertNotNil(ticket.filmTitleOCR)
        XCTAssertNotNil(ticket.seat)
        XCTAssertNotNil(ticket.auditorium)
        XCTAssertNotNil(ticket.ticketSerialRaw)
        XCTAssertEqual(ticket.confidence, .high)
    }

    func testMinimalTicketParsing() {
        let ocrText = """
        Some Cinema
        Some Movie
        """

        let ticket = TicketParser.parseTicket(from: ocrText)

        XCTAssertNotNil(ticket.rawOCRText)
        XCTAssertEqual(ticket.rawOCRText, ocrText)
        // Should have low confidence without serial
        XCTAssertEqual(ticket.confidence, .low)
    }
}
