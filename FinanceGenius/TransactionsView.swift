//
//  TransactionsView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData

struct TransactionsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    @State private var searchText = ""
    @State private var filterType: String? = nil
    @State private var showAddModal = false
    @State private var editTransaction: Transaction? = nil

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date, order: .reverse)],
        animation: .default
    ) private var allTransactions: FetchedResults<Transaction>

    private var monthStart: Date { appState.selectedMonth.startOfMonth }
    private var monthEnd: Date { appState.selectedMonth.endOfMonth }

    private var monthTransactions: [Transaction] {
        allTransactions.filter { $0.date >= monthStart && $0.date <= monthEnd }
    }

    var filteredTransactions: [Transaction] {
        monthTransactions.filter { tx in
            let matchesSearch = searchText.isEmpty ||
                (tx.title ?? "").localizedCaseInsensitiveContains(searchText)
            let matchesType = filterType == nil || tx.type == filterType
            return matchesSearch && matchesType
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Month switcher
                monthHeader

                // Filters
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip("Todas", value: nil)
                        filterChip("Receitas", value: "income")
                        filterChip("Despesas", value: "expense")
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }

                // Search
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.textMuted)
                    TextField("Buscar transações...", text: $searchText)
                        .font(.subheadline)
                }
                .padding(10)
                .background(Color.appSurface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .padding(.horizontal)
                .padding(.bottom, 8)

                // List
                if filteredTransactions.isEmpty {
                    EmptyStateView(icon: "tray", title: "Nenhuma transação", message: "Toque no + para adicionar")
                } else {
                    List {
                        ForEach(groupedTransactions.keys.sorted(by: >), id: \.self) { month in
                            Section(header: Text(month).font(.caption).foregroundColor(.textSecondary)) {
                                ForEach(groupedTransactions[month]!, id: \.id) { tx in
                                    TransactionRowView(
                                        title: tx.title,
                                        amount: tx.amount,
                                        type: tx.type,
                                        category: tx.category,
                                        status: tx.status,
                                        date: tx.date
                                    )
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        editTransaction = tx
                                    }
                                }
                                .onDelete { indexSet in
                                    deleteTransactions(in: month, at: indexSet)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Transações")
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
            .sheet(item: $editTransaction) { tx in
                TransactionModalView(isPresented: .constant(true), transaction: tx)
            }
        }
    }

    // MARK: - Month Header

    private var monthHeader: some View {
        HStack(spacing: 12) {
            Button(action: { appState.previousMonth() }) {
                Image(systemName: "chevron.left")
                    .font(.caption)
                    .foregroundColor(.brandPrimary)
            }

            Spacer()

            Text(AppFormatters.formatMonthYear(appState.selectedMonth))
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.textSecondary)

            Spacer()

            Button(action: { appState.nextMonth() }) {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.brandPrimary)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private var groupedTransactions: [String: [Transaction]] {
        Dictionary(grouping: filteredTransactions) { tx in
            AppFormatters.formatMonthYear(tx.date)
        }
    }

    private func filterChip(_ label: String, value: String?) -> some View {
        Button {
            filterType = value
        } label: {
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(filterType == value ? Color.brandPrimary : Color.appSurface)
                .foregroundColor(filterType == value ? .white : .textSecondary)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.appBorder, lineWidth: filterType == value ? 0 : 1)
                )
        }
    }

    private func deleteTransactions(in month: String, at offsets: IndexSet) {
        guard let transactions = groupedTransactions[month] else { return }
        for index in offsets {
            NotificationManager.cancel(for: transactions[index].id)
            viewContext.delete(transactions[index])
        }
        try? viewContext.save()
    }
}

// MARK: - Transaction Modal (Add / Edit)

struct TransactionModalView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var isPresented: Bool
    let transaction: Transaction?

    @State private var title = ""
    @State private var amountText = ""
    @State private var type = "expense"
    @State private var category = ""
    @State private var date = Date()
    @State private var status = "pending"
    @State private var isFixed = false

    private var isEditing: Bool { transaction != nil }

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.order)],
        predicate: NSPredicate(format: "type == %@", "expense")
    ) private var expenseCategories: FetchedResults<Category>

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.order)],
        predicate: NSPredicate(format: "type == %@", "income")
    ) private var incomeCategories: FetchedResults<Category>

    var currentCategories: [Category] {
        type == "income" ? Array(incomeCategories) : Array(expenseCategories)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Tipo") {
                    Picker("Tipo", selection: $type) {
                        Text("Receita").tag("income")
                        Text("Despesa").tag("expense")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Detalhes") {
                    TextField("Título", text: $title)
                    currencyTextField

                    if !currentCategories.isEmpty {
                        Picker("Categoria", selection: $category) {
                            Text("Selecione").tag("")
                            ForEach(currentCategories, id: \.id) { cat in
                                Text(cat.name ?? "").tag(cat.name ?? "")
                            }
                        }
                    }

                    DatePicker("Data", selection: $date, displayedComponents: .date)
                }

                Section("Status") {
                    Picker("Status", selection: $status) {
                        Text("Pendente").tag("pending")
                        Text("Pago").tag("paid")
                    }
                }

                Section {
                    Toggle("Transação Fixa", isOn: $isFixed)
                }

                if isEditing {
                    Section {
                        Button(role: .destructive) {
                            deleteTransaction()
                        } label: {
                            HStack {
                                Spacer()
                                Text("Excluir Transação")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Editar Transação" : "Nova Transação")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Atualizar" : "Salvar") { saveTransaction() }
                        .disabled(title.isEmpty || amountText.isEmpty)
                }
            }
        }
        .onAppear {
            if let tx = transaction {
                title = tx.title ?? ""
                amountText = tx.amount > 0 ? String(format: "%.2f", tx.amount).replacingOccurrences(of: ".", with: ",") : ""
                type = tx.type
                category = tx.category ?? ""
                date = tx.date
                status = tx.status
                isFixed = tx.isFixed
            }
        }
    }

    // MARK: - Currency TextField

    private var currencyTextField: some View {
        HStack(spacing: 4) {
            Text("R$")
                .foregroundColor(.textSecondary)
                .fontWeight(.medium)
            TextField("0,00", text: $amountText)
                .keyboardType(.decimalPad)
                .onChange(of: amountText) { newValue in
                    // Only allow digits and comma
                    let filtered = newValue.filter { $0.isNumber || $0 == "," }
                    if filtered != newValue {
                        amountText = filtered
                    }
                    // Limit to 2 decimal places
                    let parts = filtered.split(separator: ",", maxSplits: 1, omittingEmptySubsequences: false)
                    if parts.count == 2 && parts[1].count > 2 {
                        amountText = String(parts[0]) + "," + String(parts[1].prefix(2))
                    }
                }
        }
    }

    // MARK: - Save

    private func saveTransaction() {
        let sanitized = amountText
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard let amountValue = Double(sanitized), !title.isEmpty else { return }

        // Cancel old notification if editing
        if let existing = transaction {
            NotificationManager.cancel(for: existing.id)
        }

        let tx = transaction ?? Transaction(context: viewContext)
        tx.id = transaction?.id ?? UUID()
        tx.title = title
        tx.amount = amountValue
        tx.type = type
        tx.category = category.isEmpty ? nil : category
        tx.date = date
        tx.status = status
        tx.isFixed = isFixed

        if transaction == nil {
            tx.createdAt = Date()
        }

        try? viewContext.save()

        // Schedule notification for pending future transactions
        if status == "pending" {
            NotificationManager.schedule(for: tx)
        }

        isPresented = false
    }

    private func deleteTransaction() {
        if let tx = transaction {
            NotificationManager.cancel(for: tx.id)
            viewContext.delete(tx)
            try? viewContext.save()
        }
        isPresented = false
    }
}

// MARK: - Identifiable conformance for sheet(item:)

extension Transaction: Identifiable {
    // Transaction already has `id: UUID` from the model
}
