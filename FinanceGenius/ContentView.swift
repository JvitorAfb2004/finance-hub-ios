//
//  ContentView.swift
//  FinanceGenius
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        TabView(selection: $appState.selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Início", systemImage: "house")
                }
                .tag(0)

            TransactionsView()
                .tabItem {
                    Label("Transações", systemImage: "arrow.left.arrow.right")
                }
                .tag(1)

            FixedMonthlyView()
                .tabItem {
                    Label("Recorrentes", systemImage: "repeat")
                }
                .tag(2)

            PlanningView()
                .tabItem {
                    Label("Planejamento", systemImage: "target")
                }
                .tag(3)

            SettingsView()
                .tabItem {
                    Label("Ajustes", systemImage: "gear")
                }
                .tag(4)
        }
        .tint(.brandPrimary)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
            .environmentObject(AppState())
    }
}
