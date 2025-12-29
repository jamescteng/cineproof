//
//  ScanView.swift
//  CineProof
//
//  Scan view with camera and processing
//

import SwiftUI

struct ScanView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = ScanViewModel()
    @State private var showingCamera = false
    @State private var showingImagePicker = false
    @State private var navigateToReview = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()

                VStack {
                    if viewModel.processingState.isProcessing {
                        ProcessingView(state: viewModel.processingState)
                    } else {
                        scanOptionsView
                    }
                }
            }
            .navigationTitle("Scan Ticket")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraViewRepresentable { image in
                    showingCamera = false
                    viewModel.handleImageCaptured(image)
                } onCancel: {
                    showingCamera = false
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker { image in
                    showingImagePicker = false
                    viewModel.handleImageCaptured(image)
                }
            }
            .onChange(of: viewModel.processingState) { state in
                if case .complete(let ticket, let matches) = state {
                    navigateToReview = true
                }

                if case .error(let error) = state {
                    if case .duplicateTicket = error {
                        // Show duplicate alert
                    }
                }
            }
            .sheet(isPresented: $navigateToReview) {
                if case .complete(let ticket, let matches) = viewModel.processingState {
                    ReviewConfirmView(ticketData: ticket, filmMatches: matches)
                }
            }
        }
    }

    private var scanOptionsView: some View {
        VStack(spacing: 30) {
            Spacer()

            // Icon
            Image(systemName: "ticket.fill")
                .font(.system(size: 80))
                .foregroundColor(.white)

            Text("Scan Your Ticket")
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(.white)

            Text("Align your movie ticket stub with the camera to extract information and create your watched card")
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Spacer()

            // Options
            VStack(spacing: 16) {
                Button(action: {
                    showingCamera = true
                }) {
                    Label("Scan with Camera", systemImage: "camera.fill")
                        .font(.headline)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                }

                Button(action: {
                    showingImagePicker = true
                }) {
                    Label("Choose from Library", systemImage: "photo.fill")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(12)
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
        }
    }
}

// MARK: - CameraViewRepresentable
struct CameraViewRepresentable: UIViewControllerRepresentable {
    let onImageCaptured: (UIImage) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> CameraViewController {
        let controller = CameraViewController()
        controller.onImageCaptured = onImageCaptured
        controller.onCancel = onCancel
        return controller
    }

    func updateUIViewController(_ uiViewController: CameraViewController, context: Context) {
        // No updates needed
    }
}

// MARK: - ImagePicker
struct ImagePicker: UIViewControllerRepresentable {
    let onImagePicked: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
        // No updates needed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onImagePicked: onImagePicked)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onImagePicked: (UIImage) -> Void

        init(onImagePicked: @escaping (UIImage) -> Void) {
            self.onImagePicked = onImagePicked
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                onImagePicked(image)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}
