//
//  TransactionsView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData

struct TransactionsView: View {
    @Environment(\.managedObjectContext) private var viewContext

    @State private var searchText = ""
    @State private var filterType: String? = nil
    @State private var showAddModal = false
    @State private var selectedTab = 0 // 0 = List, 1 = Calendar

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date, order: .reverse)],
        animation: .default
    ) private var allTransactions: FetchedResults<Transaction>

    var filteredTransactions: [Transaction] {
        allTransactions.filter { tx in
            let matchesSearch = searchText.isEmpty ||
                (tx.title ?? "").localizedCaseInsensitiveContains(searchText)
            let matchesType = filterType == nil || tx.type == filterType
            return matchesSearch && matchesType
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Modo", selection: $selectedTab) {
                    Text("Lista").tag(0)
                    Text("Calendário").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                if selectedTab == 0 {
                    listView
                } else {
                    CalendarView()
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
                TransactionModalView(isPresented: $showAddModal)
            }
        }
    }

    private var listView: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip("Todas", value: nil)
                    filterChip("Receitas", value: "income")
                    filterChip("Despesas", value: "expense")
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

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
    }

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
            viewContext.delete(transactions[index])
        }
        try? viewContext.save()
    }
}

// MARK: - Transaction Modal

struct TransactionModalView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var isPresented: Bool

    @State private var title = ""
    @State private var amount = ""
    @State private var type = "expense"
    @State private var category = ""
    @State private var date = Date()
    @State private var status = "pending"
    @State private var isFixed = false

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
                    TextField("Valor", text: $amount)
                        .keyboardType(.decimalPad)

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
            }
            .navigationTitle("Nova Transação")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { saveTransaction() }
                        .disabled(title.isEmpty || amount.isEmpty)
                }
            }
        }
    }

    private func saveTransaction() {
        guard let amountValue = Double(amount.replacingOccurrences(of: ",", with: ".")),
              !title.isEmpty else { return }

        let tx = Transaction(context: viewContext)
        tx.id = UUID()
        tx.title = title
        tx.amount = amountValue
        tx.type = type
        tx.category = category.isEmpty ? nil : category
        tx.date = date
        tx.status = status
        tx.isFixed = isFixed
        tx.createdAt = Date()

        try? viewContext.save()
        isPresented = false
    }
}

struct TransactionsView_Previews: PreviewProvider {
    static var previews: some View {
        TransactionsView()
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
    }
}
