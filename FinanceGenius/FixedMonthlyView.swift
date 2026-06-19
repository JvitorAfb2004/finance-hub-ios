//
//  FixedMonthlyView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData

struct FixedMonthlyView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showAddModal = false

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date)],
        predicate: NSPredicate(format: "isFixed == YES"),
        animation: .default
    ) private var fixedTransactions: FetchedResults<Transaction>

    var body: some View {
        NavigationStack {
            Group {
                if fixedTransactions.isEmpty {
                    EmptyStateView(
                        icon: "repeat",
                        title: "Nenhum fixo mensal",
                        message: "Adicione despesas ou receitas recorrentes"
                    )
                } else {
                    List {
                        ForEach(fixedTransactions, id: \.id) { tx in
                            FixedRowView(
                                title: tx.title,
                                amount: tx.amount,
                                type: tx.type,
                                category: tx.category,
                                nextDate: nextDueDate(for: tx)
                            )
                        }
                        .onDelete(perform: deleteItems)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Recorrentes")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showAddModal = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddModal) {
                TransactionModalView(isPresented: $showAddModal, transaction: nil)
            }
        }
    }

    private func nextDueDate(for tx: Transaction) -> Date {
        let now = Date()
        let calendar = Calendar.current
        let txDay = calendar.component(.day, from: tx.date)
        let currentMonth = calendar.component(.month, from: now)
        let currentYear = calendar.component(.year, from: now)

        var components = DateComponents()
        components.year = currentYear
        components.month = currentMonth
        components.day = min(txDay, 28)

        if let candidate = calendar.date(from: components), candidate >= now.startOfDay {
            return candidate
        }
        components.month = currentMonth + 1
        return calendar.date(from: components) ?? now
    }

    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            viewContext.delete(fixedTransactions[index])
        }
        try? viewContext.save()
    }
}

// MARK: - Fixed Row

struct FixedRowView: View {
    let title: String
    let amount: Double
    let type: String
    let category: String?
    let nextDate: Date

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(type == "income" ? Color.semanticSuccessLight : Color.semanticDangerLight)
                    .frame(width: 40, height: 40)
                Image(systemName: "repeat")
                    .font(.caption)
                    .foregroundColor(type == "income" ? .semanticSuccess : .semanticDanger)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.textPrimary)
                HStack(spacing: 4) {
                    if let category = category {
                        Text(category)
                            .font(.caption)
                            .foregroundColor(.textMuted)
                        Text("•")
                            .font(.caption)
                            .foregroundColor(.textMuted)
                    }
                    Text("Próx: \(AppFormatters.formatShortDate(nextDate))")
                        .font(.caption)
                        .foregroundColor(.textMuted)
                }
            }

            Spacer()

            Text(amount.asCurrency)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(type == "income" ? .semanticSuccess : .semanticDanger)
        }
        .padding(.vertical, 4)
    }
}

struct FixedMonthlyView_Previews: PreviewProvider {
    static var previews: some View {
        FixedMonthlyView()
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
    }
}
