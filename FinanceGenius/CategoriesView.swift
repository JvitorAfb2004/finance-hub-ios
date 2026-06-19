//
//  CategoriesView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData

struct CategoriesView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @State private var showAddForm = false
    @State private var editCategory: Category? = nil

    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.order)],
        animation: .default
    ) private var categories: FetchedResults<Category>

    var body: some View {
        NavigationStack {
            List {
                Section("Receitas") {
                    let incomeCats = categories.filter { $0.type == "income" }
                    if incomeCats.isEmpty {
                        Text("Nenhuma categoria")
                            .foregroundColor(.textMuted)
                    }
                    ForEach(incomeCats, id: \.id) { cat in
                        categoryRow(cat)
                    }
                    .onDelete { offsets in
                        deleteCategories(at: offsets, from: incomeCats)
                    }
                }

                Section("Despesas") {
                    let expenseCats = categories.filter { $0.type == "expense" }
                    if expenseCats.isEmpty {
                        Text("Nenhuma categoria")
                            .foregroundColor(.textMuted)
                    }
                    ForEach(expenseCats, id: \.id) { cat in
                        categoryRow(cat)
                    }
                    .onDelete { offsets in
                        deleteCategories(at: offsets, from: expenseCats)
                    }
                }
            }
            .navigationTitle("Categorias")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fechar") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { showAddForm = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddForm) {
                CategoryFormView(isPresented: $showAddForm, editCategory: nil)
            }
            .sheet(item: $editCategory) { cat in
                CategoryFormView(isPresented: .constant(true), editCategory: cat)
            }
        }
    }

    private func categoryRow(_ cat: Category) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: cat.color ?? "#3B82F6"))
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(cat.name ?? "")
                    .font(.body)
                    .foregroundColor(.textPrimary)
                Text(cat.type == "income" ? "Receita" : "Despesa")
                    .font(.caption)
                    .foregroundColor(.textMuted)
            }

            Spacer()

            Button { editCategory = cat } label: {
                Image(systemName: "pencil")
                    .font(.caption)
                    .foregroundColor(.brandPrimary)
            }
        }
        .padding(.vertical, 2)
    }

    private func deleteCategories(at offsets: IndexSet, from list: [Category]) {
        for index in offsets {
            viewContext.delete(list[index])
        }
        try? viewContext.save()
    }
}

// MARK: - Category Form

struct CategoryFormView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Binding var isPresented: Bool
    let editCategory: Category?

    @State private var name = ""
    @State private var type = "expense"
    @State private var selectedColor = "#3B82F6"

    let colors = ["#3B82F6", "#10B981", "#EF4444", "#F59E0B", "#8B5CF6", "#EC4899",
                  "#14B8A6", "#6366F1", "#F97316", "#84CC16", "#06B6D4", "#D946EF"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Detalhes") {
                    TextField("Nome", text: $name)
                    Picker("Tipo", selection: $type) {
                        Text("Receita").tag("income")
                        Text("Despesa").tag("expense")
                    }
                }

                Section("Cor") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 36))], spacing: 10) {
                        ForEach(colors, id: \.self) { color in
                            ZStack {
                                Circle()
                                    .fill(Color(hex: color))
                                    .frame(width: 36, height: 36)
                                if color == selectedColor {
                                    Circle()
                                        .stroke(Color.textPrimary, lineWidth: 2)
                                        .frame(width: 36, height: 36)
                                    Image(systemName: "checkmark")
                                        .font(.caption2)
                                        .foregroundColor(.white)
                                }
                            }
                            .onTapGesture { selectedColor = color }
                        }
                    }
                }
            }
            .navigationTitle(editCategory == nil ? "Nova Categoria" : "Editar Categoria")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .onAppear {
            if let cat = editCategory {
                name = cat.name ?? ""
                type = cat.type
                selectedColor = cat.color ?? "#3B82F6"
            }
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        // Check for duplicates
        let request = NSFetchRequest<Category>(entityName: "Category")
        request.predicate = NSPredicate(format: "name ==[c] %@ AND type == %@ AND id != %@",
                                        trimmedName, type, editCategory?.id as CVarArg? ?? UUID() as CVarArg)
        request.fetchLimit = 1
        if let existing = try? viewContext.fetch(request), !existing.isEmpty {
            return
        }

        let cat = editCategory ?? Category(context: viewContext)
        if editCategory == nil {
            cat.id = UUID()
            // Set order to next available
            let orderRequest = NSFetchRequest<Category>(entityName: "Category")
            orderRequest.predicate = NSPredicate(format: "type == %@", type)
            orderRequest.sortDescriptors = [NSSortDescriptor(key: "order", ascending: false)]
            orderRequest.fetchLimit = 1
            if let last = try? viewContext.fetch(orderRequest).first {
                cat.order = last.order + 1
            } else {
                cat.order = 0
            }
        }
        cat.name = trimmedName
        cat.type = type
        cat.color = selectedColor

        try? viewContext.save()
        isPresented = false
    }
}

extension Category: Identifiable {
    // Category already has `id: UUID`
}
