# CineProof - Movie Ticket Scanner iOS App

**CineProof** is an iOS app that scans physical movie ticket stubs, extracts information via OCR, matches films to TMDB, and creates a beautiful local collection of "Watched Cards" with posters.

![Platform](https://img.shields.io/badge/platform-iOS%2015.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![SwiftUI](https://img.shields.io/badge/SwiftUI-3.0-green)

## Features

- 📷 **Camera Scanning** - Capture ticket stubs with live camera preview and alignment guide
- 🔍 **OCR Extraction** - On-device text recognition using Apple Vision framework
- 🎬 **Film Matching** - Automatic film identification via TMDB API with poster fetching
- 🎫 **Duplicate Detection** - Smart dedupe using serial numbers, image hashes, and metadata
- 💾 **Local Storage** - All data stored locally using Core Data (no cloud required)
- 🖼️ **Beautiful UI** - SwiftUI interface with card collections, search, and detail views
- ⚡ **Image Processing** - Perspective correction, contrast enhancement, and adaptive preprocessing

---

## Table of Contents

- [Architecture](#architecture)
- [Requirements](#requirements)
- [Setup](#setup)
- [Project Structure](#project-structure)
- [Core Modules](#core-modules)
- [Build & Run](#build--run)
- [Testing](#testing)
- [Configuration](#configuration)
- [Usage Guide](#usage-guide)
- [Troubleshooting](#troubleshooting)
- [Future Enhancements](#future-enhancements)

---

## Architecture

CineProof follows an **MVVM (Model-View-ViewModel)** architecture with clear separation of concerns:

```
┌─────────────┐
│   SwiftUI   │ ──> Views (UI Layer)
│    Views    │
└──────┬──────┘
       │
       ▼
┌─────────────┐
│  ViewModels │ ──> Business Logic & State Management
└──────┬──────┘
       │
       ▼
┌─────────────┐
│  Services   │ ──> OCR, Network, Storage, Dedupe
└──────┬──────┘
       │
       ▼
┌─────────────┐
│ Core Data + │ ──> Persistence Layer
│  File Cache │
└─────────────┘
```

### Key Design Patterns

- **MVVM**: View models manage state and orchestrate services
- **Service Layer**: Encapsulated business logic (OCR, TMDB, Dedupe)
- **Repository Pattern**: CoreDataManager abstracts data access
- **Async/Await**: Modern concurrency for OCR, network, and processing
- **Dependency Injection**: Services are injected for testability

---

## Requirements

- **iOS 15.0+**
- **Xcode 14.0+**
- **Swift 5.9+**
- **Physical iOS device** (camera required for scanning)
- **TMDB API Key** (free tier available)

---

## Setup

### 1. Clone the Repository

```bash
git clone https://github.com/yourusername/cineproof.git
cd cineproof
```

### 2. Get TMDB API Key

1. Visit [TMDB](https://www.themoviedb.org/)
2. Create a free account
3. Go to **Settings → API** and request an API key
4. Copy your API key (v3 auth)

### 3. Configure API Key

Open `CineProof/Utilities/Constants.swift` and replace the placeholder:

```swift
struct API {
    static let tmdbAPIKey = "YOUR_TMDB_API_KEY_HERE" // ← Replace this
    // ...
}
```

**Important**: Do not commit your API key to version control. Consider using a `.xcconfig` file or environment variables in production.

### 4. Open in Xcode

```bash
open CineProof.xcodeproj
```

### 5. Select Target Device

- Select a **physical iOS device** (iPhone)
- Camera and OCR work best on real hardware
- Simulator can be used for UI development but camera will not function

### 6. Build and Run

- Press `Cmd + R` or click the Run button
- Accept camera permissions when prompted

---

## Project Structure

```
CineProof/
├── App/
│   └── CineProofApp.swift              # App entry point
│
├── Models/
│   ├── CoreData/
│   │   ├── CineProof.xcdatamodeld      # Core Data model
│   │   ├── WatchedCard+CoreDataClass.swift
│   │   └── WatchedCard+CoreDataProperties.swift
│   └── DTOs/
│       ├── TicketData.swift            # Data transfer objects
│       └── TMDBModels.swift            # TMDB API response models
│
├── Services/
│   ├── OCR/
│   │   ├── OCRService.swift            # Vision framework wrapper
│   │   ├── ImagePreprocessor.swift     # Image enhancement
│   │   └── TicketParser.swift          # Field extraction logic
│   ├── Network/
│   │   ├── TMDBClient.swift            # TMDB API client
│   │   └── ImageCache.swift            # Local image cache
│   └── Storage/
│       ├── CoreDataManager.swift       # Core Data CRUD
│       └── DedupeService.swift         # Duplicate detection
│
├── ViewModels/
│   ├── HomeViewModel.swift             # Collection screen logic
│   ├── ScanViewModel.swift             # Scan & processing pipeline
│   └── ReviewViewModel.swift           # Review screen logic
│
├── Views/
│   ├── Home/
│   │   ├── HomeView.swift              # Main collection screen
│   │   └── SearchBar.swift             # Search component
│   ├── Scan/
│   │   ├── ScanView.swift              # Scan entry point
│   │   └── CameraViewController.swift  # UIKit camera
│   ├── Processing/
│   │   └── ProcessingView.swift        # Progress indicator
│   ├── Review/
│   │   └── ReviewConfirmView.swift     # Edit & confirm screen
│   ├── Detail/
│   │   └── CardDetailView.swift        # Card detail screen
│   └── Components/
│       ├── WatchedCardView.swift       # Reusable card component
│       └── PosterImageView.swift       # Async poster loader
│
├── Utilities/
│   ├── Constants.swift                 # App constants & config
│   ├── Extensions.swift                # Utility extensions
│   └── ImageHasher.swift               # Image hashing (SHA256)
│
├── Resources/
│   ├── Assets.xcassets                 # Images & colors
│   └── Info.plist                      # App configuration
│
└── CineProofTests/
    ├── ParserTests.swift               # Parser unit tests
    ├── DedupeTests.swift               # Dedupe unit tests
    └── MockData.swift                  # Test fixtures
```

---

## Core Modules

### 1. OCR Pipeline

**Location**: `Services/OCR/`

- **OCRService**: Wrapper around Apple Vision `VNRecognizeTextRequest`
- **ImagePreprocessor**: Enhances images for better OCR:
  - Rectangle detection and perspective correction
  - Contrast and sharpness enhancement
  - Noise reduction
- **TicketParser**: Extracts structured fields using regex and heuristics:
  - Serial number (primary dedupe key)
  - Film title
  - Cinema name
  - Showtime (date/time)
  - Seat and auditorium

**Key Features**:
- On-device processing (no network required)
- Accurate mode for final scan
- Fast mode for real-time preview
- Handles various ticket formats

### 2. Film Lookup (TMDB)

**Location**: `Services/Network/TMDBClient.swift`

- Search films by title and optional release year
- Fetch film details and posters
- Calculate match scores based on:
  - Title similarity (Levenshtein distance)
  - Release year proximity
  - Popularity and vote average
- Returns top 5 matches for user selection

**API Endpoints Used**:
- `/search/movie` - Search for films
- `/movie/{id}` - Get film details
- TMDB Image CDN - Poster images

### 3. Duplicate Detection

**Location**: `Services/Storage/DedupeService.swift`

**Strategy (Hierarchical)**:

1. **Primary**: Serial number (normalized)
   - Blocks save if exact match
   - Highest confidence

2. **Secondary**: Image hash (SHA256)
   - Detects same physical ticket rescanned
   - Very high confidence

3. **Fallback**: Film + Showtime + Cinema
   - Checks within 30-minute tolerance
   - Medium confidence (warns user)

**Confidence Levels**:
- **High**: Has serial number
- **Medium**: Has image hash + film + showtime
- **Low**: Minimal data

### 4. Data Persistence

**Location**: `Services/Storage/CoreDataManager.swift`

**Core Data Entity: WatchedCard**

| Attribute                  | Type     | Description                    |
|----------------------------|----------|--------------------------------|
| `id`                       | UUID     | Unique card identifier         |
| `filmProvider`             | String   | "tmdb" or other                |
| `filmProviderID`           | String   | TMDB film ID                   |
| `filmTitleCanonical`       | String   | Matched film title             |
| `filmTitleOCR`             | String   | OCR-extracted title            |
| `releaseYear`              | Int32    | Film release year              |
| `cinemaName`               | String   | Cinema/theater name            |
| `showtimeISO`              | String   | ISO 8601 showtime              |
| `seat`                     | String   | Seat number                    |
| `auditorium`               | String   | Screen/hall number             |
| `ticketSerialNormalized`   | String   | Normalized serial (dedupe key) |
| `ticketSerialRaw`          | String   | Original serial                |
| `rawOCRText`               | String   | Full OCR output                |
| `ticketImagePath`          | String   | Local ticket image path        |
| `posterImagePath`          | String   | Local poster image path        |
| `scanDateISO`              | String   | Scan timestamp                 |
| `imageHash`                | String   | SHA256 of ticket image         |
| `dedupeConfidence`         | String   | high/medium/low                |

**Image Storage**:
- Images saved to Documents directory
- Referenced by file path in Core Data
- Automatic cleanup on card deletion

### 5. Image Cache

**Location**: `Services/Network/ImageCache.swift`

- Caches poster images in Caches directory
- Max size: 100 MB
- Max age: 30 days
- Automatic LRU eviction when full
- Keyed by TMDB film ID

---

## Build & Run

### Development Build

```bash
# Open project
open CineProof.xcodeproj

# In Xcode:
# 1. Select your device
# 2. Press Cmd+R
```

### Running Tests

```bash
# Run unit tests
Cmd+U

# Or via command line:
xcodebuild test -scheme CineProof -destination 'platform=iOS Simulator,name=iPhone 15'
```

### Release Build

1. Update version in `Info.plist`
2. Archive: `Product → Archive`
3. Distribute to App Store or TestFlight

---

## Testing

### Unit Tests

**Location**: `CineProofTests/`

#### ParserTests.swift

Tests ticket parsing logic:
- Serial number extraction
- Date/time parsing
- Cinema and film title extraction
- Seat and auditorium parsing
- Complete ticket parsing

```bash
# Run parser tests
xcodebuild test -scheme CineProof -only-testing:CineProofTests/ParserTests
```

#### DedupeTests.swift

Tests duplicate detection:
- Serial number matching
- Image hash matching
- Film + showtime + cinema fuzzy matching
- Confidence level assignment
- Similarity scoring

```bash
# Run dedupe tests
xcodebuild test -scheme CineProof -only-testing:CineProofTests/DedupeTests
```

#### MockData.swift

Provides test fixtures:
- Sample OCR texts
- Sample ticket data
- Sample film matches
- Test images

---

## Configuration

### API Configuration

Edit `CineProof/Utilities/Constants.swift`:

```swift
struct API {
    static let tmdbAPIKey = "YOUR_KEY_HERE"
    static let tmdbBaseURL = "https://api.themoviedb.org/3"
    static let posterSize = "w500" // w92, w154, w185, w342, w500, w780, original
}
```

### OCR Configuration

```swift
struct OCR {
    static let minimumTextHeight: Float = 0.01
    static let recognitionLevel = "accurate" // or "fast"
    static let supportedLanguages = ["en-US"]
    static let usesLanguageCorrection = true
}
```

### Dedupe Configuration

```swift
struct Dedupe {
    static let showtimeToleranceMinutes = 30
    static let imageHashAlgorithm = "SHA256"
    static let confidenceThreshold = 0.8
}
```

### Image Processing

```swift
struct ImageProcessing {
    static let maxImageSize: CGFloat = 1920
    static let compressionQuality: CGFloat = 0.8
    static let perspectiveCorrectionConfidence: Float = 0.5
}
```

---

## Usage Guide

### 1. Scanning a Ticket

1. Tap **"Scan Ticket"** button (camera icon)
2. Choose **"Scan with Camera"** or **"Choose from Library"**
3. Align ticket within the on-screen frame
4. Tap capture button
5. Wait for processing (OCR → Film Lookup → Dedupe Check)

### 2. Reviewing Extracted Data

1. Review automatically extracted fields:
   - Film title
   - Cinema name
   - Showtime
   - Seat
   - Serial number
2. **Edit any field** if OCR made mistakes
3. **Choose correct film** if multiple matches found
4. Tap **"Save"** to add to collection

### 3. Viewing Collection

- **Home Screen** displays all cards in grid/list
- **Search** by film title or cinema name
- **Stats Banner** shows:
  - Total cards
  - Unique films
  - Unique cinemas
- Tap any card to view details

### 4. Card Details

- View full poster and ticket image
- See all extracted metadata
- **Share** card (future feature)
- **Delete** card
- View scan date and confidence level

### 5. Duplicate Handling

If duplicate detected:
- **Alert shown** with reason (serial match, image match, etc.)
- Options:
  - **View Existing Card** - See the card already saved
  - **Cancel** - Don't save duplicate
  - **Save Anyway** (advanced) - Override for low-confidence matches

---

## Troubleshooting

### OCR Not Detecting Text

**Symptoms**: "No text detected" error

**Solutions**:
1. Ensure ticket is well-lit and in focus
2. Try flattening ticket if wrinkled
3. Clean camera lens
4. Use photo library and pre-crop ticket in Photos app
5. Increase contrast of ticket image manually

### Film Not Found

**Symptoms**: "Film lookup failed" or no matches

**Solutions**:
1. Check TMDB API key is configured correctly
2. Check internet connection
3. Manually edit film title to exact TMDB title
4. Use "Search Film Again" after editing
5. Save card without film match (manual entry)

### Duplicate False Positives

**Symptoms**: Legit ticket marked as duplicate

**Solutions**:
1. Check if serial number was mis-read (edit it)
2. If same showing but different person, override and save anyway
3. Report issue if image hashing is too aggressive

### Camera Permission Denied

**Symptoms**: Camera doesn't open

**Solutions**:
1. Go to **Settings → CineProof → Camera**
2. Enable camera access
3. Restart app

### App Crashes on Scan

**Solutions**:
1. Ensure running on iOS 15.0+
2. Check device has sufficient storage
3. Try deleting and reinstalling app
4. Check Xcode console for specific error

---

## Future Enhancements

### Planned Features

- [ ] **Cloud Sync** - iCloud sync for multi-device access
- [ ] **Export Options** - CSV, JSON, PDF export of collection
- [ ] **Social Sharing** - Share cards to social media
- [ ] **Statistics Dashboard** - View watching trends, favorite cinemas
- [ ] **Barcode Scanning** - Extract serial from ticket barcodes
- [ ] **Multi-language OCR** - Support for non-English tickets
- [ ] **Cinema Profiles** - Save favorite cinemas
- [ ] **Film Ratings** - Rate and review films
- [ ] **Watch History** - Timeline view of watched films
- [ ] **Widgets** - Home screen widget with recent cards
- [ ] **Apple Watch** - Companion watchOS app

### Technical Improvements

- [ ] Background OCR processing
- [ ] Improved parsing with ML models
- [ ] Offline film database cache
- [ ] Alternative film databases (OMDb, iTunes)
- [ ] Enhanced dedupe with perceptual hashing
- [ ] Performance optimizations for large collections

---

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Code Style

- Follow Swift API Design Guidelines
- Use SwiftLint (optional)
- Write unit tests for new features
- Document public APIs with doc comments

---

## License

This project is licensed under the MIT License. See `LICENSE` file for details.

---

## Acknowledgments

- **TMDB** for providing the film database API
- **Apple** for Vision framework and Core Data
- Inspired by film collection apps like Letterboxd and IMDb

---

## Contact

For questions, issues, or suggestions:

- **GitHub Issues**: [Create an issue](https://github.com/yourusername/cineproof/issues)
- **Email**: your.email@example.com

---

## Changelog

### v1.0.0 (2024-01-XX)

- Initial release
- Camera-based ticket scanning
- OCR with Apple Vision
- TMDB film matching
- Duplicate detection
- Local Core Data storage
- SwiftUI interface
- Unit tests for parser and dedupe

---

**Built with ❤️ for movie lovers**
