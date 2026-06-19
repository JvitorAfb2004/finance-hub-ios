//
//  SettingsView.swift
//  FinanceGenius
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @State private var showCategories = false

    var body: some View {
        NavigationStack {
            List {
                Section("Preferências") {
                    Toggle(isOn: $notificationsEnabled) {
                        Label("Notificações", systemImage: "bell")
                    }
                }

                Section("Dados") {
                    Button {
                        showCategories = true
                    } label: {
                        Label("Categorias", systemImage: "tag")
                            .foregroundColor(.textPrimary)
                    }
                }

                Section("Sobre") {
                    HStack {
                        Text("Versão")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.textSecondary)
                    }
                    HStack {
                        Text("App")
                        Spacer()
                        Text("FinanceGenius")
                            .foregroundColor(.textSecondary)
                    }
                    HStack {
                        Text("Moeda")
                        Spacer()
                        Text("BRL (R$)")
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            .navigationTitle("Ajustes")
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
            .sheet(isPresented: $showCategories) {
                CategoriesView()
            }
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
