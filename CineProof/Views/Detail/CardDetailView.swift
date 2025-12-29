//
//  CardDetailView.swift
//  CineProof
//
//  Card detail screen
//

import SwiftUI

struct CardDetailView: View {
    @Environment(\.dismiss) var dismiss
    let card: WatchedCard
    @State private var showingTicketImage = false
    @State private var showingDeleteAlert = false
    @State private var showingShareSheet = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Poster
                    posterSection

                    // Film info
                    filmInfoSection

                    // Ticket details
                    ticketDetailsSection

                    // Ticket image preview
                    ticketImageSection

                    // Metadata
                    metadataSection
                }
                .padding()
            }
            .navigationTitle("Card Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                            showingShareSheet = true
                        }) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Button(role: .destructive, action: {
                            showingDeleteAlert = true
                        }) {
                            Label("Delete", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .alert("Delete Card", isPresented: $showingDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    do {
                        try CoreDataManager.shared.deleteCard(card)
                        dismiss()
                    } catch {
                        print("Failed to delete card: \(error)")
                    }
                }
            } message: {
                Text("Are you sure you want to delete this watched card? This cannot be undone.")
            }
            .fullScreenCover(isPresented: $showingTicketImage) {
                if let ticketImage = card.ticketImage {
                    ImageViewer(image: ticketImage, isPresented: $showingTicketImage)
                }
            }
        }
    }

    private var posterSection: some View {
        VStack(spacing: 12) {
            if let poster = card.posterImage {
                Image(uiImage: poster)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 250, height: 375)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .shadow(radius: 10)
            } else {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 250, height: 375)
                    .overlay(
                        Image(systemName: "film")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                    )
            }
        }
    }

    private var filmInfoSection: some View {
        VStack(spacing: 12) {
            Text(card.filmTitleCanonical ?? card.filmTitleOCR ?? "Unknown Film")
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            if card.releaseYear > 0 {
                Text("\(card.releaseYear)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Confidence badge
            HStack(spacing: 6) {
                Image(systemName: confidenceIcon)
                Text(confidenceText)
                    .font(.caption)
            }
            .foregroundColor(confidenceColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(confidenceColor.opacity(0.1))
            .cornerRadius(8)
        }
    }

    private var ticketDetailsSection: some View {
        VStack(spacing: 16) {
            Text("Ticket Details")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let cinema = card.cinemaName {
                DetailRow(icon: "building.2", label: "Cinema", value: cinema)
            }

            if let showtime = card.formattedShowtime() {
                DetailRow(icon: "calendar", label: "Showtime", value: showtime)
            }

            if let seat = card.seat {
                DetailRow(icon: "ticket", label: "Seat", value: seat)
            }

            if let auditorium = card.auditorium {
                DetailRow(icon: "film", label: "Screen", value: auditorium)
            }

            if let serial = card.ticketSerialRaw {
                DetailRow(icon: "number", label: "Serial", value: serial)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }

    private var ticketImageSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ticket Image")
                .font(.headline)

            if let ticketImage = card.ticketImage {
                Button(action: {
                    showingTicketImage = true
                }) {
                    Image(uiImage: ticketImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                }
            } else {
                Text("No ticket image available")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var metadataSection: some View {
        VStack(spacing: 12) {
            Text("Metadata")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 8) {
                MetadataRow(label: "Scan Date", value: card.formattedScanDate())

                if let provider = card.filmProvider {
                    MetadataRow(label: "Film Provider", value: provider.uppercased())
                }

                if let imageHash = card.imageHash {
                    MetadataRow(label: "Image Hash", value: String(imageHash.prefix(16)) + "...")
                }

                MetadataRow(label: "Card ID", value: card.id?.uuidString ?? "Unknown")
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    // Helper computed properties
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
            return "Verified Ticket"
        case .medium:
            return "Likely Authentic"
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

// MARK: - DetailRow
struct DetailRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack {
            Label {
                Text(label)
                    .foregroundColor(.secondary)
            } icon: {
                Image(systemName: icon)
                    .foregroundColor(.accentColor)
            }

            Spacer()

            Text(value)
                .fontWeight(.medium)
        }
        .font(.body)
    }
}

// MARK: - MetadataRow
struct MetadataRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()

            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)
        }
    }
}

// MARK: - ImageViewer
struct ImageViewer: View {
    let image: UIImage
    @Binding var isPresented: Bool
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .scaleEffect(scale)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            scale = lastScale * value
                        }
                        .onEnded { _ in
                            lastScale = scale
                            // Limit scale
                            if scale < 1 {
                                withAnimation {
                                    scale = 1
                                    lastScale = 1
                                }
                            } else if scale > 5 {
                                withAnimation {
                                    scale = 5
                                    lastScale = 5
                                }
                            }
                        }
                )

            VStack {
                HStack {
                    Spacer()
                    Button(action: {
                        isPresented = false
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .padding()
                    }
                }
                Spacer()
            }
        }
    }
}
