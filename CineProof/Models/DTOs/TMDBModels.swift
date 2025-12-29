//
//  TMDBModels.swift
//  CineProof
//
//  TMDB API response models
//

import Foundation

// MARK: - TMDB Search Response
struct TMDBSearchResponse: Codable {
    let page: Int
    let results: [TMDBMovie]
    let totalResults: Int
    let totalPages: Int

    enum CodingKeys: String, CodingKey {
        case page, results
        case totalResults = "total_results"
        case totalPages = "total_pages"
    }
}

// MARK: - TMDB Movie
struct TMDBMovie: Codable, Identifiable {
    let id: Int
    let title: String
    let originalTitle: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let popularity: Double?
    let voteAverage: Double?
    let voteCount: Int?
    let adult: Bool?
    let video: Bool?
    let genreIds: [Int]?

    enum CodingKeys: String, CodingKey {
        case id, title, overview, popularity, adult, video
        case originalTitle = "original_title"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case genreIds = "genre_ids"
    }

    var releaseYear: Int? {
        guard let dateString = releaseDate,
              let date = dateString.toDate(format: "yyyy-MM-dd") else {
            return nil
        }
        return Calendar.current.component(.year, from: date)
    }

    /// Convert to FilmMatch with calculated score
    func toFilmMatch(searchQuery: String, releaseYearHint: Int? = nil) -> FilmMatch {
        var score = 0.0

        // Title similarity (60% weight)
        let titleSimilarity = title.lowercased().similarityScore(to: searchQuery.lowercased())
        score += titleSimilarity * 0.6

        // Release year match (20% weight)
        if let releaseYearHint = releaseYearHint, let movieYear = releaseYear {
            let yearDiff = abs(movieYear - releaseYearHint)
            let yearScore = max(0, 1.0 - Double(yearDiff) / 5.0) // Penalize years far apart
            score += yearScore * 0.2
        } else {
            score += 0.1 // Partial credit if no year hint
        }

        // Popularity boost (10% weight)
        if let pop = popularity {
            let normalizedPopularity = min(pop / 100.0, 1.0)
            score += normalizedPopularity * 0.1
        }

        // Vote average boost (10% weight)
        if let vote = voteAverage {
            let normalizedVote = vote / 10.0
            score += normalizedVote * 0.1
        }

        return FilmMatch(
            id: id,
            title: title,
            releaseYear: releaseYear,
            posterPath: posterPath,
            overview: overview,
            popularity: popularity,
            matchScore: score
        )
    }
}

// MARK: - TMDB Movie Details (for future use)
struct TMDBMovieDetails: Codable {
    let id: Int
    let title: String
    let originalTitle: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let runtime: Int?
    let genres: [TMDBGenre]?
    let productionCompanies: [TMDBProductionCompany]?

    enum CodingKeys: String, CodingKey {
        case id, title, overview, runtime, genres
        case originalTitle = "original_title"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case releaseDate = "release_date"
        case productionCompanies = "production_companies"
    }
}

struct TMDBGenre: Codable {
    let id: Int
    let name: String
}

struct TMDBProductionCompany: Codable {
    let id: Int
    let name: String
    let logoPath: String?
    let originCountry: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case logoPath = "logo_path"
        case originCountry = "origin_country"
    }
}

// MARK: - String Extension for Similarity
private extension String {
    /// Calculate Levenshtein distance-based similarity score (0.0 to 1.0)
    func similarityScore(to other: String) -> Double {
        let distance = levenshteinDistance(to: other)
        let maxLength = max(self.count, other.count)
        guard maxLength > 0 else { return 1.0 }
        return 1.0 - (Double(distance) / Double(maxLength))
    }

    func levenshteinDistance(to other: String) -> Int {
        let m = self.count
        let n = other.count
        var matrix = [[Int]](repeating: [Int](repeating: 0, count: n + 1), count: m + 1)

        for i in 0...m { matrix[i][0] = i }
        for j in 0...n { matrix[0][j] = j }

        for i in 1...m {
            for j in 1...n {
                let cost = self[self.index(self.startIndex, offsetBy: i - 1)] ==
                           other[other.index(other.startIndex, offsetBy: j - 1)] ? 0 : 1
                matrix[i][j] = min(
                    matrix[i - 1][j] + 1,
                    matrix[i][j - 1] + 1,
                    matrix[i - 1][j - 1] + cost
                )
            }
        }

        return matrix[m][n]
    }
}

private extension String {
    func toDate(format: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.date(from: self)
    }
}
