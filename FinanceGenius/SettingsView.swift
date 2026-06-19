//
//  SettingsView.swift
//  FinanceGenius
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @AppStorage("currency_symbol") private var currencySymbol = "BRL"

    var body: some View {
        NavigationStack {
            List {
                Section("Preferências") {
                    Toggle(isOn: $notificationsEnabled) {
                        Label("Notificações", systemImage: "bell")
                    }

                    Picker(selection: $currencySymbol) {
                        Text("BRL (R$)").tag("BRL")
                        Text("USD ($)").tag("USD")
                    } label: {
                        Label("Moeda", systemImage: "dollarsign")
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
                }
            }
            .navigationTitle("Ajustes")
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
