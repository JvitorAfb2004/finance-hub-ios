//
//  AppState.swift
//  FinanceGenius
//

import SwiftUI

class AppState: ObservableObject {
    @Published var selectedTab = 0
    @Published var selectedMonth: Date = Date()

    func goToTab(_ tab: Int) {
        selectedTab = tab
    }

    func previousMonth() {
        selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
    }

    func nextMonth() {
        selectedMonth = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
    }

    func resetToCurrentMonth() {
        selectedMonth = Date()
    }
}
