//
//  WatchedCardView.swift
//  CineProof
//
//  Reusable card view component
//

import SwiftUI

struct WatchedCardView: View {
    let card: WatchedCard
    var compact: Bool = false

    var body: some View {
        if compact {
            compactView
        } else {
            fullView
        }
    }

    private var fullView: some View {
        HStack(spacing: 12) {
            // Poster
            posterView
                .frame(width: 80, height: 120)

            // Info
            VStack(alignment: .leading, spacing: 6) {
                Text(card.filmTitleCanonical ?? card.filmTitleOCR ?? "Unknown Film")
                    .font(.headline)
                    .lineLimit(2)

                if let cinema = card.cinemaName {
                    Label(cinema, systemImage: "building.2")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                if let showtime = card.formattedShowtime() {
                    Label(showtime, systemImage: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if let seat = card.seat {
                    Label("Seat \(seat)", systemImage: "ticket")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Confidence badge
                confidenceBadge
            }

            Spacer()
        }
        .padding(12)
        .background(Color.cardBackground)
        .cornerRadius(Constants.UI.cardCornerRadius)
        .shadow(radius: 2)
    }

    private var compactView: some View {
        VStack(alignment: .leading, spacing: 8) {
            posterView
                .frame(width: 120, height: 180)

            Text(card.filmTitleCanonical ?? card.filmTitleOCR ?? "Unknown")
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(2)
                .frame(width: 120, alignment: .leading)

            if let showtime = card.showtimeDate {
                Text(showtime, style: .date)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var posterView: some View {
        Group {
            if let posterImage = card.posterImage {
                Image(uiImage: posterImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))

                    Image(systemName: "film")
                        .font(.largeTitle)
                        .foregroundColor(.gray)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var confidenceBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: confidenceIcon)
                .font(.caption2)
            Text(confidenceText)
                .font(.caption2)
        }
        .foregroundColor(confidenceColor)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(confidenceColor.opacity(0.1))
        .cornerRadius(4)
    }

    private var confidenceIcon: String {
        switch card.dedupeConfidenceEnum {
        case .high:
            return "checkmark.shield.fill"
        case .medium:
            return "checkmark.shield"
        case .low:
            return "questionmark.circle"
        }
    }

    private var confidenceText: String {
        switch card.dedupeConfidenceEnum {
        case .high:
            return "Verified"
        case .medium:
            return "Likely"
        case .low:
            return "Uncertain"
        }
    }

    private var confidenceColor: Color {
        switch card.dedupeConfidenceEnum {
        case .high:
            return .green
        case .medium:
            return .orange
        case .low:
            return .gray
        }
    }
}
