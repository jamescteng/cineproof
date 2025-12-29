//
//  TMDBClient.swift
//  CineProof
//
//  TMDB API client for film lookup
//

import Foundation
import UIKit

class TMDBClient {
    static let shared = TMDBClient()

    private let baseURL = Constants.API.tmdbBaseURL
    private let apiKey = Constants.API.tmdbAPIKey
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.waitsForConnectivity = true
        self.session = URLSession(configuration: config)
    }

    // MARK: - Film Search

    /// Search for films by title
    func searchFilm(query: String, releaseYear: Int? = nil) async throws -> [FilmMatch] {
        guard !apiKey.isEmpty && apiKey != "YOUR_TMDB_API_KEY_HERE" else {
            throw ProcessingError.networkError("TMDB API key not configured")
        }

        var components = URLComponents(string: "\(baseURL)/search/movie")
        components?.queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "include_adult", value: "false"),
            URLQueryItem(name: "language", value: "en-US"),
            URLQueryItem(name: "page", value: "1")
        ]

        // Add year filter if provided
        if let year = releaseYear {
            components?.queryItems?.append(URLQueryItem(name: "year", value: String(year)))
        }

        guard let url = components?.url else {
            throw ProcessingError.networkError("Invalid URL")
        }

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProcessingError.networkError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            throw ProcessingError.networkError("HTTP \(httpResponse.statusCode)")
        }

        let decoder = JSONDecoder()
        let searchResponse = try decoder.decode(TMDBSearchResponse.self, from: data)

        // Convert to FilmMatch with calculated scores
        let matches = searchResponse.results.map { movie in
            movie.toFilmMatch(searchQuery: query, releaseYearHint: releaseYear)
        }

        // Sort by match score (descending)
        return matches.sorted { $0.matchScore > $1.matchScore }
    }

    // MARK: - Film Details

    /// Get detailed information about a specific film
    func getFilmDetails(id: Int) async throws -> TMDBMovieDetails {
        guard !apiKey.isEmpty && apiKey != "YOUR_TMDB_API_KEY_HERE" else {
            throw ProcessingError.networkError("TMDB API key not configured")
        }

        var components = URLComponents(string: "\(baseURL)/movie/\(id)")
        components?.queryItems = [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "language", value: "en-US")
        ]

        guard let url = components?.url else {
            throw ProcessingError.networkError("Invalid URL")
        }

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProcessingError.networkError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            throw ProcessingError.networkError("HTTP \(httpResponse.statusCode)")
        }

        let decoder = JSONDecoder()
        return try decoder.decode(TMDBMovieDetails.self, from: data)
    }

    // MARK: - Poster Download

    /// Download poster image
    func downloadPoster(from match: FilmMatch) async throws -> UIImage {
        guard let posterURL = match.posterURL else {
            throw ProcessingError.networkError("No poster URL available")
        }

        let (data, response) = try await session.data(from: posterURL)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProcessingError.networkError("Invalid response")
        }

        guard httpResponse.statusCode == 200 else {
            throw ProcessingError.networkError("HTTP \(httpResponse.statusCode)")
        }

        guard let image = UIImage(data: data) else {
            throw ProcessingError.networkError("Invalid image data")
        }

        return image
    }

    /// Download poster from URL string
    func downloadPoster(from urlString: String) async throws -> UIImage {
        guard let url = URL(string: urlString) else {
            throw ProcessingError.networkError("Invalid URL")
        }

        let (data, response) = try await session.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw ProcessingError.networkError("Failed to download image")
        }

        guard let image = UIImage(data: data) else {
            throw ProcessingError.networkError("Invalid image data")
        }

        return image
    }

    // MARK: - Helper Methods

    /// Validate API key is configured
    func isAPIKeyConfigured() -> Bool {
        return !apiKey.isEmpty && apiKey != "YOUR_TMDB_API_KEY_HERE"
    }

    /// Get poster URL for a given poster path
    func getPosterURL(posterPath: String, size: String = Constants.API.posterSize) -> URL? {
        let urlString = "\(Constants.API.tmdbImageBaseURL)/\(size)\(posterPath)"
        return URL(string: urlString)
    }
}
