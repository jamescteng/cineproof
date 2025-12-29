//
//  ProcessingView.swift
//  CineProof
//
//  Processing state view
//

import SwiftUI

struct ProcessingView: View {
    let state: ProcessingState

    var body: some View {
        VStack(spacing: 30) {
            Spacer()

            // Progress indicator
            if state.isProcessing {
                ProgressView()
                    .scaleEffect(1.5)
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
            } else if case .error = state {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.orange)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.green)
            }

            // Status text
            Text(state.displayMessage)
                .font(.title3)
                .fontWeight(.medium)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            // Progress steps
            if state.isProcessing {
                progressSteps
            }

            Spacer()

            // Error actions
            if case .error(let error) = state {
                errorActions(error: error)
            }
        }
        .padding()
    }

    private var progressSteps: some View {
        VStack(alignment: .leading, spacing: 12) {
            stepRow(title: "Read text", completed: isStepCompleted(.runningOCR))
            stepRow(title: "Extract info", completed: isStepCompleted(.parsingFields))
            stepRow(title: "Find film", completed: isStepCompleted(.identifyingFilm))
            stepRow(title: "Fetch poster", completed: isStepCompleted(.fetchingPoster))
        }
        .padding()
        .background(Color.white.opacity(0.1))
        .cornerRadius(12)
    }

    private func stepRow(title: String, completed: Bool) -> some View {
        HStack {
            Image(systemName: completed ? "checkmark.circle.fill" : "circle")
                .foregroundColor(completed ? .green : .white.opacity(0.5))

            Text(title)
                .foregroundColor(.white)

            Spacer()
        }
    }

    private func isStepCompleted(_ step: ProcessingState) -> Bool {
        // Simple step tracking - can be enhanced
        switch (state, step) {
        case (.runningOCR, .runningOCR),
             (.parsingFields, .runningOCR),
             (.identifyingFilm, .runningOCR),
             (.fetchingPoster, .runningOCR),
             (.checkingDuplicate, .runningOCR),
             (.complete, .runningOCR):
            return true

        case (.parsingFields, .parsingFields),
             (.identifyingFilm, .parsingFields),
             (.fetchingPoster, .parsingFields),
             (.checkingDuplicate, .parsingFields),
             (.complete, .parsingFields):
            return true

        case (.identifyingFilm, .identifyingFilm),
             (.fetchingPoster, .identifyingFilm),
             (.checkingDuplicate, .identifyingFilm),
             (.complete, .identifyingFilm):
            return true

        case (.fetchingPoster, .fetchingPoster),
             (.checkingDuplicate, .fetchingPoster),
             (.complete, .fetchingPoster):
            return true

        default:
            return false
        }
    }

    private func errorActions(error: ProcessingError) -> some View {
        VStack(spacing: 12) {
            if case .duplicateTicket = error {
                Button("View Existing Card") {
                    // Handle navigation
                }
                .buttonStyle(PrimaryButtonStyle())
            }

            Button("Try Again") {
                // Handle retry
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .padding(.horizontal, 40)
    }
}

// MARK: - Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.white)
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.white.opacity(0.2))
            .cornerRadius(12)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}
