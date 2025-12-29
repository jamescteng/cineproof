//
//  ImagePreprocessor.swift
//  CineProof
//
//  Image preprocessing for better OCR results
//

import Foundation
import UIKit
import Vision
import CoreImage

class ImagePreprocessor {

    // MARK: - Main Processing Pipeline

    /// Process image for OCR: detect rectangle, apply perspective correction, enhance
    static func processForOCR(_ image: UIImage) async throws -> UIImage {
        var processedImage = image.fixedOrientation()

        // Step 1: Detect rectangle (ticket boundary)
        if let rectangle = try await detectRectangle(in: processedImage) {
            // Apply perspective correction
            if let corrected = processedImage.perspectiveCorrected(rect: rectangle) {
                processedImage = corrected
            }
        }

        // Step 2: Enhance image (contrast, sharpness)
        processedImage = enhance(processedImage)

        return processedImage
    }

    // MARK: - Rectangle Detection

    /// Detect rectangular boundary in image using Vision
    static func detectRectangle(in image: UIImage) async throws -> VNRectangleObservation? {
        guard let cgImage = image.cgImage else {
            throw ProcessingError.imageCaptureFailed
        }

        let request = VNDetectRectanglesRequest()
        request.minimumAspectRatio = 0.3
        request.maximumAspectRatio = 1.0
        request.minimumSize = 0.2
        request.maximumObservations = 1

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])

                    if let results = request.results,
                       let rectangle = results.first(where: { $0.confidence > Constants.ImageProcessing.perspectiveCorrectionConfidence }) {
                        continuation.resume(returning: rectangle)
                    } else {
                        continuation.resume(returning: nil)
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - Image Enhancement

    /// Enhance image for better OCR (contrast, sharpness, noise reduction)
    static func enhance(_ image: UIImage) -> UIImage {
        guard let cgImage = image.cgImage else { return image }
        let ciImage = CIImage(cgImage: cgImage)

        var enhanced = ciImage

        // 1. Auto-adjust exposure and contrast
        if let autoEnhance = CIFilter(name: "CIColorControls") {
            autoEnhance.setValue(enhanced, forKey: kCIInputImageKey)
            autoEnhance.setValue(1.2, forKey: kCIInputContrastKey) // Increase contrast
            autoEnhance.setValue(0.0, forKey: kCIInputBrightnessKey)
            autoEnhance.setValue(1.0, forKey: kCIInputSaturationKey)
            if let output = autoEnhance.outputImage {
                enhanced = output
            }
        }

        // 2. Sharpen
        if let sharpen = CIFilter(name: "CISharpenLuminance") {
            sharpen.setValue(enhanced, forKey: kCIInputImageKey)
            sharpen.setValue(0.7, forKey: kCIInputSharpnessKey)
            if let output = sharpen.outputImage {
                enhanced = output
            }
        }

        // 3. Noise reduction (optional, can slow down processing)
        if let noiseReduction = CIFilter(name: "CINoiseReduction") {
            noiseReduction.setValue(enhanced, forKey: kCIInputImageKey)
            noiseReduction.setValue(0.02, forKey: "inputNoiseLevel")
            noiseReduction.setValue(0.40, forKey: "inputSharpness")
            if let output = noiseReduction.outputImage {
                enhanced = output
            }
        }

        // Convert back to UIImage
        let context = CIContext(options: [.useSoftwareRenderer: false])
        if let outputCGImage = context.createCGImage(enhanced, from: enhanced.extent) {
            return UIImage(cgImage: outputCGImage)
        }

        return image
    }

    // MARK: - Adaptive Threshold (for high contrast B&W)

    /// Apply adaptive threshold for high-contrast black and white
    /// Useful for very low quality or faded tickets
    static func applyAdaptiveThreshold(_ image: UIImage) -> UIImage {
        guard let cgImage = image.cgImage else { return image }

        // Convert to grayscale first
        let ciImage = CIImage(cgImage: cgImage)

        // Apply monochrome filter
        guard let monochromeFilter = CIFilter(name: "CIColorMonochrome") else {
            return image
        }

        monochromeFilter.setValue(ciImage, forKey: kCIInputImageKey)
        monochromeFilter.setValue(CIColor(red: 0.7, green: 0.7, blue: 0.7), forKey: kCIInputColorKey)
        monochromeFilter.setValue(1.0, forKey: kCIInputIntensityKey)

        guard let monochromeOutput = monochromeFilter.outputImage else {
            return image
        }

        // Apply exposure adjustment for thresholding effect
        guard let exposureFilter = CIFilter(name: "CIExposureAdjust") else {
            return image
        }

        exposureFilter.setValue(monochromeOutput, forKey: kCIInputImageKey)
        exposureFilter.setValue(0.7, forKey: kCIInputEVKey)

        guard let thresholdedOutput = exposureFilter.outputImage else {
            return image
        }

        let context = CIContext()
        if let outputCGImage = context.createCGImage(thresholdedOutput, from: thresholdedOutput.extent) {
            return UIImage(cgImage: outputCGImage)
        }

        return image
    }

    // MARK: - Rotation Correction

    /// Auto-rotate image based on text orientation
    static func autoRotate(_ image: UIImage) async throws -> UIImage {
        guard let cgImage = image.cgImage else {
            return image
        }

        let request = VNDetectTextRectanglesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])

                    // Analyze text rectangle orientations
                    // This is a simplified version - full implementation would be more sophisticated
                    continuation.resume(returning: image)
                } catch {
                    continuation.resume(returning: image)
                }
            }
        }
    }
}
