//
//  CalendarView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData

struct CalendarView: View {
    @Environment(\.managedObjectContext) private var viewContext

    @State private var currentMonth = Date()
    @State private var selectedDate: Date? = nil

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date)],
        animation: .default
    ) private var allTransactions: FetchedResults<Transaction>

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { currentMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth } label: {
                    Image(systemName: "chevron.left")
                }
                Spacer()
                Text(AppFormatters.formatMonthYear(currentMonth))
                    .font(.headline)
                    .foregroundColor(.textPrimary)
                Spacer()
                Button { currentMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth } label: {
                    Image(systemName: "chevron.right")
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            HStack {
                ForEach(["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"], id: \.self) { day in
                    Text(day)
                        .font(.caption2)
                        .foregroundColor(.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(daysInMonth(), id: \.self) { date in
                    if let date = date {
                        DayCellView(
                            date: date,
                            isSelected: selectedDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false,
                            hasTransactions: transactionsForDay(date).isEmpty == false,
                            transactionCount: transactionsForDay(date).count
                        )
                        .onTapGesture {
                            selectedDate = date
                        }
                    } else {
                        Color.clear
                    }
                }
            }
            .padding(4)

            if let selectedDate = selectedDate {
                let dayTxs = transactionsForDay(selectedDate)
                if !dayTxs.isEmpty {
                    List {
                        Section(header: Text(AppFormatters.formatShortDate(selectedDate)).font(.caption)) {
                            ForEach(dayTxs, id: \.id) { tx in
                                TransactionRowView(
                                    title: tx.title,
                                    amount: tx.amount,
                                    type: tx.type,
                                    category: tx.category,
                                    status: tx.status,
                                    date: tx.date
                                )
                            }
                        }
                    }
                    .listStyle(.plain)
                } else {
                    EmptyStateView(icon: "calendar.day", title: "Sem transações", message: "Nenhuma transação neste dia")
                }
            }
        }
    }

    private func daysInMonth() -> [Date?] {
        guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)),
              let range = calendar.range(of: .day, in: .month, for: start) else { return [] }

        let firstWeekday = calendar.component(.weekday, from: start)
        var days: [Date?] = Array(repeating: nil, count: firstWeekday - 1)

        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: start) {
                days.append(date)
            }
        }
        return days
    }

    private func transactionsForDay(_ date: Date) -> [Transaction] {
        allTransactions.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }
}

// MARK: - Day Cell

struct DayCellView: View {
    let date: Date
    let isSelected: Bool
    let hasTransactions: Bool
    let transactionCount: Int

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: 2) {
            Text("\(calendar.component(.day, from: date))")
                .font(.caption)
                .fontWeight(isSelected ? .bold : .regular)
                .foregroundColor(isSelected ? .white : .textPrimary)
                .frame(width: 28, height: 28)
                .background(isSelected ? Color.brandPrimary : Color.clear)
                .clipShape(Circle())

            if hasTransactions {
                HStack(spacing: 3) {
                    Circle().fill(Color.semanticSuccess).frame(width: 4, height: 4)
                    Circle().fill(Color.semanticDanger).frame(width: 4, height: 4)
                }
            }
        }
        .frame(height: 38)
    }
}

struct CalendarView_Previews: PreviewProvider {
    static var previews: some View {
        CalendarView()
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
    }
}
