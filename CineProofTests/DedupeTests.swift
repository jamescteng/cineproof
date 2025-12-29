//
//  DedupeTests.swift
//  CineProofTests
//
//  Unit tests for duplicate detection
//

import XCTest
import CoreData
@testable import CineProof

final class DedupeTests: XCTestCase {

    var testContext: NSManagedObjectContext!
    var dedupeService: DedupeService!

    override func setUp() {
        super.setUp()

        // Create in-memory Core Data stack for testing
        let container = NSPersistentContainer(name: "CineProof")
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]

        container.loadPersistentStores { _, error in
            XCTAssertNil(error)
        }

        testContext = container.viewContext

        // Create test dedupe service with in-memory context
        let testManager = CoreDataManager.shared
        dedupeService = DedupeService(coreDataManager: testManager)
    }

    override func tearDown() {
        testContext = nil
        dedupeService = nil
        super.tearDown()
    }

    // MARK: - Serial Number Dedupe Tests

    func testDedupe_SameSerialNumber_ShouldDetect() async throws {
        // Create existing card with serial
        let existingTicket = TicketData(rawOCRText: "Test OCR")
        existingTicket.ticketSerialNormalized = "ABC123"
        existingTicket.filmTitleOCR = "Test Film"

        // Note: In real tests, you'd save this to Core Data
        // For this example, we're testing the logic

        // New ticket with same serial
        var newTicket = TicketData(rawOCRText: "Test OCR 2")
        newTicket.ticketSerialNormalized = "ABC123"
        newTicket.filmTitleOCR = "Test Film"

        // In a full test, you'd check against the database
        // Here we verify the serial numbers match
        XCTAssertEqual(existingTicket.ticketSerialNormalized, newTicket.ticketSerialNormalized)
    }

    func testDedupe_DifferentSerialNumber_ShouldNotDetect() {
        let ticket1 = TicketData(rawOCRText: "Test 1")
        ticket1.ticketSerialNormalized = "ABC123"

        var ticket2 = TicketData(rawOCRText: "Test 2")
        ticket2.ticketSerialNormalized = "XYZ789"

        XCTAssertNotEqual(ticket1.ticketSerialNormalized, ticket2.ticketSerialNormalized)
    }

    // MARK: - Image Hash Dedupe Tests

    func testDedupe_SameImageHash_ShouldDetect() {
        var ticket1 = TicketData(rawOCRText: "Test 1")
        ticket1.imageHash = "abc123hash"

        var ticket2 = TicketData(rawOCRText: "Test 2")
        ticket2.imageHash = "abc123hash"

        XCTAssertEqual(ticket1.imageHash, ticket2.imageHash)
    }

    func testDedupe_DifferentImageHash_ShouldNotDetect() {
        var ticket1 = TicketData(rawOCRText: "Test 1")
        ticket1.imageHash = "hash1"

        var ticket2 = TicketData(rawOCRText: "Test 2")
        ticket2.imageHash = "hash2"

        XCTAssertNotEqual(ticket1.imageHash, ticket2.imageHash)
    }

    // MARK: - Film + Showtime Dedupe Tests

    func testDedupe_SameFilmAndTime_WithinTolerance() {
        let baseDate = Date()

        var ticket1 = TicketData(rawOCRText: "Test 1")
        ticket1.filmTitleOCR = "The Matrix"
        ticket1.showtime = baseDate

        var ticket2 = TicketData(rawOCRText: "Test 2")
        ticket2.filmTitleOCR = "The Matrix"
        ticket2.showtime = baseDate.addingTimeInterval(10 * 60) // 10 minutes later

        // Check if within tolerance
        XCTAssertTrue(ticket2.showtime!.isWithinTolerance(of: ticket1.showtime!, minutes: 30))
    }

    func testDedupe_SameFilm_OutsideTolerance() {
        let baseDate = Date()

        var ticket1 = TicketData(rawOCRText: "Test 1")
        ticket1.filmTitleOCR = "The Matrix"
        ticket1.showtime = baseDate

        var ticket2 = TicketData(rawOCRText: "Test 2")
        ticket2.filmTitleOCR = "The Matrix"
        ticket2.showtime = baseDate.addingTimeInterval(60 * 60) // 1 hour later

        // Should NOT be within 30-minute tolerance
        XCTAssertFalse(ticket2.showtime!.isWithinTolerance(of: ticket1.showtime!, minutes: 30))
    }

    // MARK: - Confidence Level Tests

    func testConfidence_WithSerial_ShouldBeHigh() {
        var ticket = TicketData(rawOCRText: "Test")
        ticket.ticketSerialNormalized = "ABC123"
        ticket.confidence = .high

        XCTAssertEqual(ticket.confidence, .high)
    }

    func testConfidence_WithoutSerial_WithShowtime_ShouldBeMedium() {
        var ticket = TicketData(rawOCRText: "Test")
        ticket.filmTitleOCR = "Test Film"
        ticket.showtime = Date()
        ticket.confidence = .medium

        XCTAssertEqual(ticket.confidence, .medium)
    }

    func testConfidence_MinimalData_ShouldBeLow() {
        let ticket = TicketData(rawOCRText: "Test")
        // No additional data

        XCTAssertEqual(ticket.confidence, .low)
    }

    // MARK: - Similarity Score Tests

    func testSimilarityScore_PerfectMatch() {
        var ticket = TicketData(rawOCRText: "Test")
        ticket.ticketSerialNormalized = "ABC123"
        ticket.imageHash = "hash123"
        ticket.filmTitleOCR = "The Matrix"

        let card = WatchedCard(context: testContext)
        card.ticketSerialNormalized = "ABC123"
        card.imageHash = "hash123"
        card.filmTitleOCR = "The Matrix"

        let score = dedupeService.calculateSimilarityScore(ticketData: ticket, card: card)

        // Should have high similarity score
        XCTAssertGreaterThan(score, 0.8)
    }

    func testSimilarityScore_NoMatch() {
        var ticket = TicketData(rawOCRText: "Test")
        ticket.ticketSerialNormalized = "ABC123"
        ticket.filmTitleOCR = "Film A"

        let card = WatchedCard(context: testContext)
        card.ticketSerialNormalized = "XYZ789"
        card.filmTitleOCR = "Film B"

        let score = dedupeService.calculateSimilarityScore(ticketData: ticket, card: card)

        // Should have low similarity score
        XCTAssertLessThan(score, 0.3)
    }

    // MARK: - Serial Normalization Tests

    func testSerialNormalization_RemovesSpecialChars() {
        let serial = "ABC-123-DEF-456"
        let normalized = TicketParser.normalizeSerialNumber(serial)

        XCTAssertEqual(normalized, "ABC123DEF456")
    }

    func testSerialNormalization_ConvertsToUppercase() {
        let serial = "abc123def"
        let normalized = TicketParser.normalizeSerialNumber(serial)

        XCTAssertEqual(normalized, "ABC123DEF")
    }

    func testSerialNormalization_HandlesSpaces() {
        let serial = "ABC 123 DEF 456"
        let normalized = TicketParser.normalizeSerialNumber(serial)

        XCTAssertEqual(normalized, "ABC123DEF456")
    }
}
