//
//  TicketParser.swift
//  CineProof
//
//  Parse structured data from OCR text
//

import Foundation

class TicketParser {

    // MARK: - Main Parse Method

    /// Parse ticket data from OCR text
    static func parseTicket(from ocrText: String) -> TicketData {
        var ticketData = TicketData(rawOCRText: ocrText)

        let lines = ocrText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        // Parse serial number (most critical for dedupe)
        ticketData.ticketSerialRaw = extractSerialNumber(from: lines)
        if let serial = ticketData.ticketSerialRaw {
            ticketData.ticketSerialNormalized = normalizeSerialNumber(serial)
            ticketData.confidence = .high
        }

        // Parse showtime (date and time)
        ticketData.showtime = extractShowtime(from: lines)

        // Parse cinema name
        ticketData.cinemaName = extractCinemaName(from: lines)

        // Parse film title
        ticketData.filmTitleOCR = extractFilmTitle(from: lines, cinemaName: ticketData.cinemaName)

        // Parse seat
        ticketData.seat = extractSeat(from: lines)

        // Parse auditorium/screen
        ticketData.auditorium = extractAuditorium(from: lines)

        // Update confidence based on extracted data
        if ticketData.ticketSerialNormalized != nil {
            ticketData.confidence = .high
        } else if ticketData.showtime != nil && ticketData.filmTitleOCR != nil {
            ticketData.confidence = .medium
        } else {
            ticketData.confidence = .low
        }

        return ticketData
    }

    // MARK: - Serial Number Extraction

    /// Extract serial/order/transaction number
    static func extractSerialNumber(from lines: [String]) -> String? {
        for line in lines {
            // Check if line contains serial keywords
            if line.containsAny(of: Constants.Parsing.serialKeywords) {
                // Extract alphanumeric sequence from this line
                let components = line.components(separatedBy: .whitespaces)
                for component in components {
                    // Look for patterns like: ABC123456, 123456, etc.
                    if component.count >= 6 && component.rangeOfCharacter(from: .alphanumerics.inverted) == nil {
                        return component
                    }
                }

                // Try to extract number sequence
                let numbers = line.extractNumbers()
                if numbers.count >= 6 {
                    return numbers
                }
            }

            // Also check for standalone long alphanumeric strings (likely serial)
            if line.count >= 8 && line.count <= 30 {
                let alphanumericOnly = line.components(separatedBy: .alphanumerics.inverted).joined()
                if alphanumericOnly.count >= 8 {
                    return alphanumericOnly
                }
            }
        }

        return nil
    }

    /// Normalize serial number for comparison
    static func normalizeSerialNumber(_ serial: String) -> String {
        return serial
            .uppercased()
            .components(separatedBy: .alphanumerics.inverted)
            .joined()
    }

    // MARK: - Date/Time Extraction

    /// Extract showtime date and time
    static func extractShowtime(from lines: [String]) -> Date? {
        let dateFormatters = createDateFormatters()

        // Try to find date and time in text
        for line in lines {
            // Try each date format
            for formatter in dateFormatters {
                if let date = formatter.date(from: line) {
                    return date
                }

                // Try partial matches (date might span multiple words)
                let words = line.components(separatedBy: .whitespaces)
                for i in 0..<words.count {
                    for j in i..<min(i + 5, words.count) {
                        let substring = words[i...j].joined(separator: " ")
                        if let date = formatter.date(from: substring) {
                            return date
                        }
                    }
                }
            }
        }

        // Try to extract date and time separately
        var foundDate: Date?
        var foundTime: TimeInterval?

        for line in lines {
            // Look for date patterns
            if foundDate == nil {
                foundDate = extractDate(from: line)
            }

            // Look for time patterns
            if foundTime == nil {
                foundTime = extractTime(from: line)
            }
        }

        // Combine date and time if both found
        if let date = foundDate, let timeInterval = foundTime {
            return date.addingTimeInterval(timeInterval)
        }

        return foundDate // Return date only if time not found
    }

    private static func extractDate(from text: String) -> Date? {
        let datePatterns = [
            "yyyy-MM-dd", "MM/dd/yyyy", "dd/MM/yyyy",
            "MMM dd, yyyy", "dd MMM yyyy", "MMMM dd, yyyy"
        ]

        for pattern in datePatterns {
            let formatter = DateFormatter()
            formatter.dateFormat = pattern
            formatter.locale = Locale(identifier: "en_US_POSIX")

            if let date = formatter.date(from: text) {
                return date
            }
        }

        return nil
    }

    private static func extractTime(from text: String) -> TimeInterval? {
        // Look for time patterns: HH:MM, H:MM AM/PM
        let timePattern = #"(\d{1,2}):(\d{2})\s*(AM|PM|am|pm)?"#
        guard let regex = try? NSRegularExpression(pattern: timePattern) else {
            return nil
        }

        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else {
            return nil
        }

        guard let hourRange = Range(match.range(at: 1), in: text),
              let minuteRange = Range(match.range(at: 2), in: text) else {
            return nil
        }

        var hour = Int(text[hourRange]) ?? 0
        let minute = Int(text[minuteRange]) ?? 0

        // Handle AM/PM
        if match.range(at: 3).location != NSNotFound,
           let periodRange = Range(match.range(at: 3), in: text) {
            let period = text[periodRange].uppercased()
            if period == "PM" && hour < 12 {
                hour += 12
            } else if period == "AM" && hour == 12 {
                hour = 0
            }
        }

        return TimeInterval(hour * 3600 + minute * 60)
    }

    private static func createDateFormatters() -> [DateFormatter] {
        let formats = [
            "yyyy-MM-dd HH:mm",
            "MM/dd/yyyy HH:mm",
            "dd/MM/yyyy HH:mm",
            "MMM dd, yyyy HH:mm",
            "MMMM dd, yyyy h:mm a",
            "dd MMM yyyy HH:mm",
            "yyyy-MM-dd'T'HH:mm:ss"
        ]

        return formats.map { format in
            let formatter = DateFormatter()
            formatter.dateFormat = format
            formatter.locale = Locale(identifier: "en_US_POSIX")
            return formatter
        }
    }

    // MARK: - Cinema Name Extraction

    /// Extract cinema name
    static func extractCinemaName(from lines: [String]) -> String? {
        // Cinema name is often in first few lines and contains cinema keywords
        let topLines = Array(lines.prefix(5))

        for line in topLines {
            if line.containsAny(of: Constants.Parsing.cinemaBrands) {
                // Clean up the line
                return line.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        // Fallback: return first non-empty line (often cinema name)
        return topLines.first
    }

    // MARK: - Film Title Extraction

    /// Extract film title (heuristic-based)
    static func extractFilmTitle(from lines: [String], cinemaName: String?) -> String? {
        // Film title often appears after cinema name and before showtime
        // Usually in ALL CAPS or Title Case and longer than 3 chars

        for (index, line) in lines.enumerated() {
            // Skip cinema name line
            if let cinema = cinemaName, line.contains(cinema) {
                continue
            }

            // Skip lines with common ticket keywords
            if line.containsAny(of: ["ticket", "seat", "row", "screen", "showing", "date", "time"]) {
                continue
            }

            // Film titles are usually 3-50 characters
            if line.count >= 3 && line.count <= 50 {
                // Check if it's mostly letters (not numbers or symbols)
                let letterCount = line.filter { $0.isLetter }.count
                if Double(letterCount) / Double(line.count) > 0.6 {
                    return line.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
        }

        return nil
    }

    // MARK: - Seat Extraction

    /// Extract seat information
    static func extractSeat(from lines: [String]) -> String? {
        let seatPattern = #"(?:Seat|Row|R)\s*:?\s*([A-Z]?\d+[A-Z]?)"#
        guard let regex = try? NSRegularExpression(pattern: seatPattern, options: .caseInsensitive) else {
            return nil
        }

        for line in lines {
            let range = NSRange(line.startIndex..., in: line)
            if let match = regex.firstMatch(in: line, range: range),
               let seatRange = Range(match.range(at: 1), in: line) {
                return String(line[seatRange])
            }
        }

        return nil
    }

    // MARK: - Auditorium Extraction

    /// Extract auditorium/screen number
    static func extractAuditorium(from lines: [String]) -> String? {
        let screenPattern = #"(?:Screen|Hall|Auditorium|Theatre)\s*:?\s*(\d+|[A-Z])"#
        guard let regex = try? NSRegularExpression(pattern: screenPattern, options: .caseInsensitive) else {
            return nil
        }

        for line in lines {
            let range = NSRange(line.startIndex..., in: line)
            if let match = regex.firstMatch(in: line, range: range),
               let screenRange = Range(match.range(at: 1), in: line) {
                return String(line[screenRange])
            }
        }

        return nil
    }
}
