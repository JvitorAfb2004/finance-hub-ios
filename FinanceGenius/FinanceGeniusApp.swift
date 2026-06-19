//
//  FinanceGeniusApp.swift
//  FinanceGenius
//

import SwiftUI

@main
struct FinanceGeniusApp: App {
    @StateObject private var appState = AppState()
    @AppStorage("user_name") private var userName: String = ""
    @State private var showOnboarding = false

    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(appState)
                .onAppear {
                    NotificationManager.requestPermission()
                    if userName.isEmpty {
                        showOnboarding = true
                    }
                }
                .sheet(isPresented: $showOnboarding, onDismiss: {
                    if userName.isEmpty {
                        userName = "Usuário"
                    }
                }) {
                    OnboardingView(userName: $userName, isPresented: $showOnboarding)
                }
        }
    }
}
