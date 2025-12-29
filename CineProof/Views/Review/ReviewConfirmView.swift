//
//  ReviewConfirmView.swift
//  CineProof
//
//  Review and confirm screen
//

import SwiftUI

struct ReviewConfirmView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: ReviewViewModel
    @State private var showingFilmPicker = false
    @State private var showingSuccessAlert = false

    init(ticketData: TicketData, filmMatches: [FilmMatch]) {
        _viewModel = StateObject(wrappedValue: ReviewViewModel(ticketData: ticketData, filmMatches: filmMatches))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Poster preview
                    posterSection

                    // Editable fields
                    fieldsSection

                    // Film matches (if multiple)
                    if viewModel.filmMatches.count > 1 {
                        filmMatchesSection
                    }

                    // Raw OCR preview
                    ocrPreviewSection
                }
                .padding()
            }
            .navigationTitle("Review & Confirm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            let success = await viewModel.saveCard()
                            if success {
                                showingSuccessAlert = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                    dismiss()
                                }
                            }
                        }
                    }
                    .disabled(!viewModel.canSave() || viewModel.isSaving)
                    .fontWeight(.semibold)
                }
            }
            .alert("Card Saved!", isPresented: $showingSuccessAlert) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Your watched card has been added to your collection")
            }
            .alert("Error", isPresented: .constant(viewModel.saveError != nil)) {
                Button("OK") {
                    viewModel.saveError = nil
                }
            } message: {
                Text(viewModel.saveError ?? "")
            }
        }
    }

    private var posterSection: some View {
        VStack(spacing: 12) {
            if let poster = viewModel.posterImage {
                Image(uiImage: poster)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 200, height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 8)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 200, height: 300)
                    .overlay(
                        VStack {
                            Image(systemName: "film")
                                .font(.largeTitle)
                                .foregroundColor(.gray)
                            Text("No Poster")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    )
            }

            if viewModel.selectedFilm != nil {
                Button(action: {
                    showingFilmPicker = true
                }) {
                    Text("Change Film")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
            }
        }
        .sheet(isPresented: $showingFilmPicker) {
            FilmPickerView(matches: viewModel.filmMatches, selectedFilm: $viewModel.selectedFilm)
        }
    }

    private var fieldsSection: some View {
        VStack(spacing: 16) {
            Text("Ticket Information")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Film title
            VStack(alignment: .leading, spacing: 4) {
                Text("Film Title")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Film Title", text: $viewModel.editableTitle)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }

            // Cinema
            VStack(alignment: .leading, spacing: 4) {
                Text("Cinema")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Cinema Name", text: $viewModel.editableCinema)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }

            // Showtime
            VStack(alignment: .leading, spacing: 4) {
                Text("Showtime")
                    .font(.caption)
                    .foregroundColor(.secondary)
                DatePicker("", selection: $viewModel.editableShowtime, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
            }

            // Seat
            VStack(alignment: .leading, spacing: 4) {
                Text("Seat (Optional)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Seat", text: $viewModel.editableSeat)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }

            // Serial
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Serial Number (Optional)")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if !viewModel.editableSerial.isEmpty {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
                TextField("Serial Number", text: $viewModel.editableSerial)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }

            // Re-search button
            Button(action: {
                Task {
                    await viewModel.searchFilmManually()
                }
            }) {
                Label("Search Film Again", systemImage: "magnifyingglass")
                    .font(.caption)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }

    private var filmMatchesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Other Film Matches")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.filmMatches) { match in
                        FilmMatchCard(match: match, isSelected: viewModel.selectedFilm?.id == match.id)
                            .onTapGesture {
                                viewModel.selectFilm(match)
                            }
                    }
                }
            }
        }
    }

    private var ocrPreviewSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Raw OCR Text")
                .font(.caption)
                .foregroundColor(.secondary)

            DisclosureGroup("View Raw Text") {
                ScrollView {
                    Text(viewModel.ticketData.rawOCRText)
                        .font(.system(.caption, design: .monospaced))
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 150)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

// MARK: - FilmMatchCard
struct FilmMatchCard: View {
    let match: FilmMatch
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 8) {
            PosterImageView(filmMatch: match)
                .frame(width: 100, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(spacing: 4) {
                Text(match.title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                if let year = match.releaseYear {
                    Text("\(year)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Text(String(format: "%.0f%% match", match.matchScore * 100))
                    .font(.caption2)
                    .foregroundColor(.accentColor)
            }
            .frame(width: 100)
        }
        .padding(8)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
    }
}

// MARK: - FilmPickerView
struct FilmPickerView: View {
    @Environment(\.dismiss) var dismiss
    let matches: [FilmMatch]
    @Binding var selectedFilm: FilmMatch?

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(matches) { match in
                        Button(action: {
                            selectedFilm = match
                            dismiss()
                        }) {
                            HStack(spacing: 12) {
                                PosterImageView(filmMatch: match)
                                    .frame(width: 60, height: 90)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(match.title)
                                        .font(.headline)
                                        .foregroundColor(.primary)

                                    if let year = match.releaseYear {
                                        Text("\(year)")
                                            .font(.subheadline)
                                            .foregroundColor(.secondary)
                                    }

                                    if let overview = match.overview {
                                        Text(overview)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(2)
                                    }
                                }

                                Spacer()

                                if selectedFilm?.id == match.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.accentColor)
                                }
                            }
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Choose Film")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
