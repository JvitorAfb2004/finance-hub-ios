//
//  DashboardView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData
import Charts

struct DashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState
    @AppStorage("user_name") private var userName = ""

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date, order: .reverse)]
    ) private var allTransactions: FetchedResults<Transaction>

    @FetchRequest(sortDescriptors: [SortDescriptor(\.createdAt, order: .reverse)])
    private var limits: FetchedResults<SpendingLimit>

    let calendar = Calendar.current

    private var monthStart: Date {
        appState.selectedMonth.startOfMonth
    }

    private var monthEnd: Date {
        appState.selectedMonth.endOfMonth
    }

    private var monthTransactions: [Transaction] {
        allTransactions.filter { $0.date >= monthStart && $0.date <= monthEnd }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header with month switcher
                    monthHeaderView

                    // Metrics Grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        MetricCardView(
                            title: "Receitas",
                            value: totalIncome.asCurrency,
                            icon: "arrow.down",
                            color: .semanticSuccess
                        )
                        MetricCardView(
                            title: "Despesas",
                            value: totalExpense.asCurrency,
                            icon: "arrow.up",
                            color: .semanticDanger
                        )
                        MetricCardView(
                            title: "Saldo",
                            value: balance.asCurrency,
                            icon: "dollarsign",
                            color: balance >= 0 ? .semanticSuccess : .semanticDanger
                        )
                        MetricCardView(
                            title: "Lucro Líq.",
                            value: netProfit.asCurrency,
                            icon: "chart.pie",
                            color: .brandPrimary
                        )
                    }

                    // Chart
                    if !monthlyChartData.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Receitas × Despesas")
                                .font(.headline)
                                .foregroundColor(.textPrimary)

                            Chart(monthlyChartData, id: \.month) { item in
                                BarMark(
                                    x: .value("Mês", item.monthLabel),
                                    y: .value("Valor", item.income)
                                )
                                .foregroundStyle(Color.semanticSuccess)
                                .position(by: .value("Tipo", "Receitas"))

                                BarMark(
                                    x: .value("Mês", item.monthLabel),
                                    y: .value("Valor", item.expense)
                                )
                                .foregroundStyle(Color.semanticDanger)
                                .position(by: .value("Tipo", "Despesas"))
                            }
                            .chartForegroundStyleScale([
                                "Receitas": Color.semanticSuccess,
                                "Despesas": Color.semanticDanger,
                            ])
                            .frame(height: 200)
                        }
                        .padding()
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    // Spending Limit Alerts
                    let activeAlerts = limits.filter { $0.amount > 0 }
                    if !activeAlerts.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeaderView(title: "Limites de Gastos")
                            ForEach(activeAlerts, id: \.id) { limit in
                                limitAlertRow(limit)
                            }
                        }
                        .padding()
                        .background(Color.appSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    // Recent Transactions
                    recentTransactionsSection
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("Início")
        }
    }

    // MARK: - Month Header

    private var monthHeaderView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Olá, \(userName.isEmpty ? "" : userName)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.textPrimary)

            HStack(spacing: 12) {
                Button(action: { appState.previousMonth() }) {
                    Image(systemName: "chevron.left")
                        .font(.caption)
                        .foregroundColor(.brandPrimary)
                }

                Text(AppFormatters.formatMonthYear(appState.selectedMonth))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.textSecondary)

                Button(action: { appState.nextMonth() }) {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.brandPrimary)
                }

                if !calendar.isDate(appState.selectedMonth, equalTo: Date(), toGranularity: .month) {
                    Button("Hoje") { appState.resetToCurrentMonth() }
                        .font(.caption)
                        .foregroundColor(.brandPrimary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Computed Values

    private var totalIncome: Double {
        monthTransactions.filter { $0.type == "income" && $0.status == "paid" }
            .reduce(0) { $0 + $1.amount }
    }

    private var totalExpense: Double {
        monthTransactions.filter { $0.type == "expense" && $0.status == "paid" }
            .reduce(0) { $0 + $1.amount }
    }

    private var balance: Double { totalIncome - totalExpense }

    private var netProfit: Double {
        let income = monthTransactions.filter { $0.type == "income" && $0.status == "paid" }.reduce(0) { $0 + $1.amount }
        let expense = monthTransactions.filter { $0.type == "expense" && $0.status == "paid" }.reduce(0) { $0 + $1.amount }
        return income - expense
    }

    private var monthlyChartData: [(month: Date, monthLabel: String, income: Double, expense: Double)] {
        let now = appState.selectedMonth
        var result: [(Date, String, Double, Double)] = []
        for i in (0..<6).reversed() {
            if let month = calendar.date(byAdding: .month, value: -i, to: now) {
                let start = month.startOfMonth
                let end = month.endOfMonth
                let income = allTransactions
                    .filter { $0.type == "income" && $0.status == "paid" && $0.date >= start && $0.date <= end }
                    .reduce(0) { $0 + $1.amount }
                let expense = allTransactions
                    .filter { $0.type == "expense" && $0.status == "paid" && $0.date >= start && $0.date <= end }
                    .reduce(0) { $0 + $1.amount }
                let label = AppFormatters.monthName.string(from: month).capitalized
                result.append((month, label, income, expense))
            }
        }
        return result
    }

    private func limitAlertRow(_ limit: SpendingLimit) -> some View {
        let spent = monthTransactions
            .filter { $0.type == "expense" && $0.status == "paid" }
            .filter { tx in
                guard let cat = tx.category else { return false }
                return limit.category == nil || cat == limit.category
            }
            .reduce(0) { $0 + $1.amount }
        let progress = limit.amount > 0 ? spent / limit.amount : 0
        let isOver = progress > 1

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(limit.name ?? "Limite")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Text("\(spent.asCurrency) / \(limit.amount.asCurrency)")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            ProgressBarView(progress: min(progress, 1), color: isOver ? .semanticDanger : .brandPrimary)
            if isOver {
                Text("\(Int((progress - 1) * 100))% acima do limite")
                    .font(.caption2)
                    .foregroundColor(.semanticDanger)
            }
        }
    }

    private var recentTransactionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(
                title: "Transações Recentes",
                actionLabel: "Ver todas"
            ) {
                appState.goToTab(1)
            }

            let recent = Array(monthTransactions.prefix(5))
            if recent.isEmpty {
                EmptyStateView(icon: "tray", title: "Nenhuma transação", message: "Adicione sua primeira transação")
            } else {
                ForEach(recent, id: \.id) { tx in
                    TransactionRowView(
                        title: tx.title,
                        amount: tx.amount,
                        type: tx.type,
                        category: tx.category,
                        status: tx.status,
                        date: tx.date
                    )
                    Divider()
                }
            }
        }
        .padding()
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct DashboardView_Previews: PreviewProvider {
    static var previews: some View {
        DashboardView()
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
            .environmentObject(AppState())
    }
}
