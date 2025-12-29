//
//  CineProofApp.swift
//  CineProof
//
//  Main app entry point
//

import SwiftUI

@main
struct CineProofApp: App {
    @StateObject private var coreDataManager = CoreDataManager.shared

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(\.managedObjectContext, coreDataManager.viewContext)
        }
    }
}
