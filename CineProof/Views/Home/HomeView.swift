//
//  HomeView.swift
//  CineProof
//
//  Main home/collection screen
//

import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var showingScanView = false
    @State private var showingSettings = false
    @State private var selectedCard: WatchedCard?

    var body: some View {
        NavigationView {
            ZStack {
                if viewModel.cards.isEmpty && !viewModel.isLoading {
                    emptyStateView
                } else {
                    cardListView
                }

                // Error banner
                if let error = viewModel.error {
                    VStack {
                        Spacer()
                        Text(error)
                            .font(.caption)
                            .padding()
                            .background(Color.red.opacity(0.9))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                            .padding()
                    }
                }
            }
            .navigationTitle("CineProof")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button(action: { showingSettings = true }) {
                            Label("Settings", systemImage: "gear")
                        }

                        Button(role: .destructive, action: {
                            viewModel.deleteAllCards()
                        }) {
                            Label("Delete All Cards", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingScanView = true
                    }) {
                        Image(systemName: "camera.fill")
                            .font(.title3)
                    }
                }
            }
            .onAppear {
                viewModel.loadCards()
            }
            .sheet(isPresented: $showingScanView) {
                ScanView()
            }
            .sheet(item: $selectedCard) { card in
                CardDetailView(card: card)
            }
            .alert("Delete Card", isPresented: $viewModel.showingDeleteAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    if let card = viewModel.cardToDelete {
                        viewModel.deleteCard(card)
                    }
                }
            } message: {
                Text("Are you sure you want to delete this card?")
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "ticket")
                .font(.system(size: 80))
                .foregroundColor(.gray)

            Text("No Scanned Tickets")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Scan your first movie ticket stub to create your watched film collection")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button(action: {
                showingScanView = true
            }) {
                Label("Scan Ticket", systemImage: "camera.fill")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.accentColor)
                    .cornerRadius(12)
            }
            .padding(.top, 20)
        }
        .padding()
    }

    private var cardListView: some View {
        VStack(spacing: 0) {
            // Search bar
            SearchBar(text: $viewModel.searchQuery)
                .padding()

            // Stats banner
            statsBanner

            // Card list
            if viewModel.isLoading {
                ProgressView()
                    .padding()
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.cards) { card in
                            Button(action: {
                                selectedCard = card
                            }) {
                                WatchedCardView(card: card)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    viewModel.confirmDelete(card)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
        }
    }

    private var statsBanner: some View {
        HStack(spacing: 20) {
            statItem(value: viewModel.getCardCount(), label: "Cards")
            Divider().frame(height: 30)
            statItem(value: viewModel.getUniqueFilmsCount(), label: "Films")
            Divider().frame(height: 30)
            statItem(value: viewModel.getCinemasCount(), label: "Cinemas")
        }
        .padding(.vertical, 12)
        .padding(.horizontal)
        .background(Color.secondaryBackground)
    }

    private func statItem(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title2)
                .fontWeight(.bold)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}
