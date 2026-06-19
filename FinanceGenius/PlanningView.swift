//
//  PlanningView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData

struct PlanningView: View {
    @State private var selectedTab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Seção", selection: $selectedTab) {
                    Text("Limites").tag(0)
                    Text("Metas Financeiras").tag(1)
                    Text("Metas de Vendas").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                switch selectedTab {
                case 0: SpendingLimitView()
                case 1: FinancialGoalView()
                case 2: SalesTargetView()
                default: EmptyView()
                }
            }
            .background(Color.appBackground)
            .navigationTitle("Planejamento")
        }
    }
}

// MARK: - Spending Limits

struct SpendingLimitView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showAddModal = false
    @State private var editLimit: SpendingLimit? = nil

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.createdAt)],
        animation: .default
    ) private var limits: FetchedResults<SpendingLimit>

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.order)],
        predicate: NSPredicate(format: "type == %@", "expense")
    ) private var categories: FetchedResults<Category>

    var body: some View {
        Group {
            if limits.isEmpty {
                EmptyStateView(icon: "target", title: "Nenhum limite", message: "Crie limites de gastos por categoria")
            } else {
                List {
                    ForEach(limits, id: \.id) { limit in
                        SpendingLimitRowView(limit: limit)
                            .contentShape(Rectangle())
                            .onTapGesture { editLimit = limit }
                    }
                    .onDelete(perform: deleteLimits)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAddModal = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddModal) {
            SpendingLimitFormView(isPresented: $showAddModal, editLimit: nil)
        }
        .sheet(item: $editLimit) { limit in
            SpendingLimitFormView(isPresented: .constant(true), editLimit: limit)
        }
    }

    private func deleteLimits(at offsets: IndexSet) {
        for index in offsets {
            viewContext.delete(limits[index])
        }
        try? viewContext.save()
    }
}

struct SpendingLimitRowView: View {
    @ObservedObject var limit: SpendingLimit
    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date)]
    ) private var allTransactions: FetchedResults<Transaction>

    private var spent: Double {
        let start = Date().startOfMonth
        let end = Date().endOfMonth
        return allTransactions
            .filter { $0.type == "expense" && $0.status == "paid" && $0.date >= start && $0.date <= end }
            .filter { tx in
                guard let cat = tx.category else { return false }
                return limit.category == nil || cat == limit.category
            }
            .reduce(0) { $0 + $1.amount }
    }

    private var progress: Double {
        limit.amount > 0 ? spent / limit.amount : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(limit.name ?? "Limite")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.textPrimary)
                Spacer()
                Text("\(spent.asCurrency) / \(limit.amount.asCurrency)")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            ProgressBarView(progress: min(progress, 1), color: progress > 1 ? .semanticDanger : .brandPrimary)
            if progress > 1 {
                Text("\(Int((progress - 1) * 100))% acima do limite")
                    .font(.caption2)
                    .foregroundColor(.semanticDanger)
            } else if progress > 0.8 {
                Text("\(Int((1 - progress) * 100))% restante")
                    .font(.caption2)
                    .foregroundColor(.semanticWarning)
            }
        }
        .padding(.vertical, 4)
    }
}

struct SpendingLimitFormView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var isPresented: Bool
    let editLimit: SpendingLimit?

    @State private var name = ""
    @State private var amount = ""
    @State private var selectedCategory = ""
    @FetchRequest(sortDescriptors: [SortDescriptor(\.order)])
    private var categories: FetchedResults<Category>

    var body: some View {
        NavigationStack {
            Form {
                Section("Detalhes") {
                    TextField("Nome do limite", text: $name)
                    TextField("Valor limite", text: $amount)
                        .keyboardType(.decimalPad)
                    Picker("Categoria", selection: $selectedCategory) {
                        Text("Todas").tag("")
                        ForEach(categories, id: \.id) { cat in
                            Text(cat.name ?? "").tag(cat.name ?? "")
                        }
                    }
                }
            }
            .navigationTitle(editLimit == nil ? "Novo Limite" : "Editar Limite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(name.isEmpty || amount.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard let amountValue = Double(amount.replacingOccurrences(of: ",", with: ".")),
              !name.isEmpty else { return }

        let limit = editLimit ?? SpendingLimit(context: viewContext)
        if editLimit == nil { limit.id = UUID(); limit.createdAt = Date() }
        limit.name = name
        limit.amount = amountValue
        limit.category = selectedCategory.isEmpty ? nil : selectedCategory
        limit.month = Int16(Calendar.current.component(.month, from: Date()))
        limit.year = Int16(Calendar.current.component(.year, from: Date()))

        try? viewContext.save()
        isPresented = false
    }
}

// MARK: - Financial Goals

struct FinancialGoalView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showAddModal = false
    @State private var editGoal: FinancialGoal? = nil

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.createdAt)],
        animation: .default
    ) private var goals: FetchedResults<FinancialGoal>

    var body: some View {
        Group {
            if goals.isEmpty {
                EmptyStateView(icon: "star", title: "Nenhuma meta", message: "Crie metas financeiras para acompanhar")
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(goals, id: \.id) { goal in
                            FinancialGoalCardView(goal: goal)
                                .onTapGesture { editGoal = goal }
                        }
                    }
                    .padding()
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAddModal = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddModal) {
            GoalFormView(isPresented: $showAddModal, editGoal: nil)
        }
        .sheet(item: $editGoal) { goal in
            GoalFormView(isPresented: .constant(true), editGoal: goal)
        }
    }
}

struct FinancialGoalCardView: View {
    @ObservedObject var goal: FinancialGoal

    private var progress: Double {
        goal.targetAmount > 0 ? min(goal.currentAmount / goal.targetAmount, 1) : 0
    }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.appBorder, lineWidth: 6)
                    .frame(width: 60, height: 60)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color(hex: goal.color ?? "#3B82F6"), lineWidth: 6)
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(-90))

                Text("\(Int(progress * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.textPrimary)
            }

            Text(goal.name ?? "Meta")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.textPrimary)
                .lineLimit(1)

            Text(goal.currentAmount.asCurrency)
                .font(.caption2)
                .foregroundColor(.textSecondary)

            if let deadline = goal.deadline {
                Text("Até \(AppFormatters.formatShortDate(deadline))")
                    .font(.caption2)
                    .foregroundColor(.textMuted)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct GoalFormView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var isPresented: Bool
    let editGoal: FinancialGoal?

    @State private var name = ""
    @State private var targetAmount = ""
    @State private var currentAmount = ""
    @State private var category = "savings"
    @State private var deadline = Date()
    @State private var hasDeadline = false
    @State private var selectedColor = "#3B82F6"

    let colors = ["#3B82F6", "#10B981", "#EF4444", "#F59E0B", "#8B5CF6", "#EC4899"]
    let categories = [
        ("savings", "Economia"),
        ("investment", "Investimento"),
        ("debtPayoff", "Quitar Dívida"),
        ("purchase", "Compra"),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Detalhes") {
                    TextField("Nome da meta", text: $name)
                    TextField("Valor alvo", text: $targetAmount)
                        .keyboardType(.decimalPad)
                    TextField("Valor atual", text: $currentAmount)
                        .keyboardType(.decimalPad)
                }

                Section("Categoria") {
                    Picker("Tipo", selection: $category) {
                        ForEach(categories, id: \.0) { cat in
                            Text(cat.1).tag(cat.0)
                        }
                    }
                }

                Section("Prazo") {
                    Toggle("Definir prazo", isOn: $hasDeadline)
                    if hasDeadline {
                        DatePicker("Data limite", selection: $deadline, displayedComponents: .date)
                    }
                }

                Section("Cor") {
                    HStack(spacing: 12) {
                        ForEach(colors, id: \.self) { color in
                            Circle()
                                .fill(Color(hex: color))
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Circle()
                                        .stroke(color == selectedColor ? Color.textPrimary : Color.clear, lineWidth: 2)
                                )
                                .onTapGesture { selectedColor = color }
                        }
                    }
                }
            }
            .navigationTitle(editGoal == nil ? "Nova Meta" : "Editar Meta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(name.isEmpty || targetAmount.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard let target = Double(targetAmount.replacingOccurrences(of: ",", with: ".")),
              !name.isEmpty else { return }

        let goal = editGoal ?? FinancialGoal(context: viewContext)
        if editGoal == nil { goal.id = UUID(); goal.createdAt = Date() }
        goal.name = name
        goal.targetAmount = target
        goal.currentAmount = Double(currentAmount.replacingOccurrences(of: ",", with: ".")) ?? 0
        goal.category = category
        goal.color = selectedColor
        goal.deadline = hasDeadline ? deadline : nil

        try? viewContext.save()
        isPresented = false
    }
}

// MARK: - Sales Targets

struct SalesTargetView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showAddModal = false

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.year, order: .reverse), SortDescriptor(\.month, order: .reverse)],
        animation: .default
    ) private var salesTargets: FetchedResults<SalesTarget>

    var body: some View {
        Group {
            if salesTargets.isEmpty {
                EmptyStateView(icon: "chart.bar", title: "Nenhuma meta de vendas", message: "Adicione metas para acompanhar")
            } else {
                List {
                    ForEach(groupedTargets.keys.sorted(by: >), id: \.self) { key in
                        Section(header: Text(key).font(.caption).foregroundColor(.textSecondary)) {
                            ForEach(groupedTargets[key]!, id: \.id) { target in
                                SalesTargetRowView(target: target)
                            }
                            .onDelete { offsets in
                                deleteTargets(in: key, at: offsets)
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAddModal = true } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddModal) {
            SalesTargetFormView(isPresented: $showAddModal)
        }
    }

    private var groupedTargets: [String: [SalesTarget]] {
        Dictionary(grouping: salesTargets) { target in
            let monthName = AppFormatters.monthName.string(from: DateFormatter().date(from: "\(target.month)/01/2000") ?? Date()).capitalized
            return "\(monthName) \(target.year)"
        }
    }

    private func deleteTargets(in group: String, at offsets: IndexSet) {
        guard let targets = groupedTargets[group] else { return }
        for index in offsets {
            viewContext.delete(targets[index])
        }
        try? viewContext.save()
    }
}

struct SalesTargetRowView: View {
    @ObservedObject var target: SalesTarget

    @FetchRequest(sortDescriptors: [SortDescriptor(\.date)])
    private var allTransactions: FetchedResults<Transaction>

    private var achieved: Double {
        let start = Calendar.current.date(from: DateComponents(year: Int(target.year), month: Int(target.month), day: 1)) ?? Date()
        let end = Calendar.current.date(byAdding: DateComponents(month: 1, day: -1), to: start) ?? Date()
        return allTransactions
            .filter { $0.type == "income" && $0.status == "paid" && $0.date >= start && $0.date <= end }
            .reduce(0) { $0 + $1.amount }
    }

    private var progress: Double {
        target.targetAmount > 0 ? min(achieved / target.targetAmount, 1) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    if let channel = target.channel, !channel.isEmpty {
                        Text(channel)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.textPrimary)
                    }
                    if let seller = target.seller, !seller.isEmpty {
                        Text("Vendedor: \(seller)")
                            .font(.caption)
                            .foregroundColor(.textMuted)
                    }
                }
                Spacer()
                Text("\(achieved.asCurrency) / \(target.targetAmount.asCurrency)")
                    .font(.caption)
                    .foregroundColor(.textSecondary)
            }
            ProgressBarView(progress: progress, color: progress >= 1 ? .semanticSuccess : .brandPrimary)
        }
        .padding(.vertical, 4)
    }
}

struct SalesTargetFormView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var isPresented: Bool

    @State private var amount = ""
    @State private var channel = ""
    @State private var seller = ""
    @State private var selectedMonth = Calendar.current.component(.month, from: Date())
    @State private var selectedYear = Calendar.current.component(.year, from: Date())

    var body: some View {
        NavigationStack {
            Form {
                Section("Meta") {
                    TextField("Valor da meta", text: $amount)
                        .keyboardType(.decimalPad)
                    TextField("Canal (opcional)", text: $channel)
                    TextField("Vendedor (opcional)", text: $seller)
                }

                Section("Período") {
                    Picker("Mês", selection: $selectedMonth) {
                        ForEach(1...12, id: \.self) { month in
                            Text(AppFormatters.monthName.string(from: DateFormatter().date(from: "\(month)/01/2000") ?? Date()).capitalized).tag(Int16(month))
                        }
                    }
                    Picker("Ano", selection: $selectedYear) {
                        ForEach(2024...2030, id: \.self) { year in
                            Text("\(year)").tag(Int16(year))
                        }
                    }
                }
            }
            .navigationTitle("Nova Meta de Vendas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(amount.isEmpty)
                }
            }
        }
    }

    private func save() {
        guard let amountValue = Double(amount.replacingOccurrences(of: ",", with: ".")) else { return }
        let target = SalesTarget(context: viewContext)
        target.id = UUID()
        target.targetAmount = amountValue
        target.channel = channel.isEmpty ? nil : channel
        target.seller = seller.isEmpty ? nil : seller
        target.month = Int16(selectedMonth)
        target.year = Int16(selectedYear)
        target.createdAt = Date()
        try? viewContext.save()
        isPresented = false
    }
}

struct PlanningView_Previews: PreviewProvider {
    static var previews: some View {
        PlanningView()
            .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
    }
}
