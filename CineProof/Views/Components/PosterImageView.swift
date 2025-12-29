//
//  PosterImageView.swift
//  CineProof
//
//  Async poster image loader view
//

import SwiftUI

struct PosterImageView: View {
    let filmMatch: FilmMatch
    @State private var image: UIImage?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if isLoading {
                ZStack {
                    Rectangle()
                        .fill(Color.gray.opacity(0.1))

                    ProgressView()
                }
            } else {
                placeholderView
            }
        }
        .onAppear {
            loadImage()
        }
    }

    private var placeholderView: some View {
        ZStack {
            Rectangle()
                .fill(Color.gray.opacity(0.2))

            VStack(spacing: 8) {
                Image(systemName: "film")
                    .font(.title)
                    .foregroundColor(.gray)

                Text("No Poster")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func loadImage() {
        // Check cache first
        if let cached = ImageCache.shared.retrieveTMDBPoster(filmID: filmMatch.id) {
            self.image = cached
            return
        }

        // Download
        isLoading = true
        Task {
            do {
                let downloaded = try await TMDBClient.shared.downloadPoster(from: filmMatch)
                await MainActor.run {
                    self.image = downloaded
                    self.isLoading = false
                    ImageCache.shared.cacheTMDBPoster(downloaded, filmID: filmMatch.id)
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                }
            }
        }
    }
}
