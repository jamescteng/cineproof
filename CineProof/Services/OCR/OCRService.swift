//
//  OCRService.swift
//  CineProof
//
//  OCR service using Apple Vision framework
//

import Foundation
import UIKit
import Vision

class OCRService {

    // MARK: - Main OCR Method

    /// Perform OCR on ticket image
    static func recognizeText(in image: UIImage) async throws -> String {
        // Preprocess image
        let processedImage = try await ImagePreprocessor.processForOCR(image)

        guard let cgImage = processedImage.cgImage else {
            throw ProcessingError.ocrFailed
        }

        // Create Vision request
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = Constants.OCR.supportedLanguages
        request.usesLanguageCorrection = Constants.OCR.usesLanguageCorrection
        request.minimumTextHeight = Constants.OCR.minimumTextHeight

        // Perform request
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])

                    guard let results = request.results, !results.isEmpty else {
                        continuation.resume(throwing: ProcessingError.noTextDetected)
                        return
                    }

                    // Extract text from results
                    let recognizedText = results.compactMap { observation in
                        observation.topCandidates(1).first?.string
                    }.joined(separator: "\n")

                    if recognizedText.isEmpty {
                        continuation.resume(throwing: ProcessingError.noTextDetected)
                    } else {
                        continuation.resume(returning: recognizedText)
                    }
                } catch {
                    continuation.resume(throwing: ProcessingError.ocrFailed)
                }
            }
        }
    }

    // MARK: - OCR with Bounding Boxes

    /// Perform OCR and return text with spatial information
    static func recognizeTextWithBounds(in image: UIImage) async throws -> [TextObservation] {
        let processedImage = try await ImagePreprocessor.processForOCR(image)

        guard let cgImage = processedImage.cgImage else {
            throw ProcessingError.ocrFailed
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = Constants.OCR.supportedLanguages
        request.usesLanguageCorrection = Constants.OCR.usesLanguageCorrection

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])

                    guard let results = request.results, !results.isEmpty else {
                        continuation.resume(throwing: ProcessingError.noTextDetected)
                        return
                    }

                    let observations = results.compactMap { observation -> TextObservation? in
                        guard let candidate = observation.topCandidates(1).first else {
                            return nil
                        }

                        return TextObservation(
                            text: candidate.string,
                            confidence: candidate.confidence,
                            boundingBox: observation.boundingBox
                        )
                    }

                    continuation.resume(returning: observations)
                } catch {
                    continuation.resume(throwing: ProcessingError.ocrFailed)
                }
            }
        }
    }

    // MARK: - Fast OCR (for real-time preview)

    /// Fast OCR for real-time camera preview feedback
    static func fastRecognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw ProcessingError.ocrFailed
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast // Fast mode for preview
        request.minimumTextHeight = 0.03 // Larger text only

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])

                    guard let results = request.results, !results.isEmpty else {
                        continuation.resume(returning: "")
                        return
                    }

                    let recognizedText = results.compactMap { observation in
                        observation.topCandidates(1).first?.string
                    }.joined(separator: " ")

                    continuation.resume(returning: recognizedText)
                } catch {
                    continuation.resume(returning: "")
                }
            }
        }
    }
}

// MARK: - TextObservation
struct TextObservation: Identifiable {
    let id = UUID()
    let text: String
    let confidence: Float
    let boundingBox: CGRect

    var isHighConfidence: Bool {
        confidence > 0.8
    }

    var isMediumConfidence: Bool {
        confidence > 0.5 && confidence <= 0.8
    }
}
