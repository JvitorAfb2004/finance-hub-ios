//
//  PersistenceController.swift
//  FinanceGenius
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "FinanceGenius", managedObjectModel: Self.model)
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved Core Data error: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        seedDefaultCategories(context: container.viewContext)
    }

    // MARK: - Programmatic Core Data Model

    static var model: NSManagedObjectModel = {
        let model = NSManagedObjectModel()

        // --- Transaction Entity ---
        let transactionEntity = NSEntityDescription()
        transactionEntity.name = "Transaction"
        transactionEntity.managedObjectClassName = "Transaction"

        var transactionProps: [NSAttributeDescription] = []
        for (name, type, isOptional) in [
            ("id", NSAttributeType.UUIDAttributeType, false),
            ("type", NSAttributeType.stringAttributeType, false),
            ("title", NSAttributeType.stringAttributeType, false),
            ("amount", NSAttributeType.doubleAttributeType, false),
            ("date", NSAttributeType.dateAttributeType, false),
            ("status", NSAttributeType.stringAttributeType, false),
            ("category", NSAttributeType.stringAttributeType, true),
            ("isFixed", NSAttributeType.booleanAttributeType, false),
            ("recurrenceId", NSAttributeType.UUIDAttributeType, true),
            ("notes", NSAttributeType.stringAttributeType, true),
            ("createdAt", NSAttributeType.dateAttributeType, false),
        ] {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = isOptional
            transactionProps.append(attr)
        }
        transactionEntity.properties = transactionProps

        // --- Category Entity ---
        let categoryEntity = NSEntityDescription()
        categoryEntity.name = "Category"
        categoryEntity.managedObjectClassName = "Category"

        var categoryProps: [NSAttributeDescription] = []
        for (name, type, isOptional) in [
            ("id", NSAttributeType.UUIDAttributeType, false),
            ("name", NSAttributeType.stringAttributeType, false),
            ("type", NSAttributeType.stringAttributeType, false),
            ("color", NSAttributeType.stringAttributeType, true),
            ("order", NSAttributeType.integer16AttributeType, false),
        ] {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = isOptional
            categoryProps.append(attr)
        }
        categoryEntity.properties = categoryProps

        // --- SpendingLimit Entity ---
        let limitEntity = NSEntityDescription()
        limitEntity.name = "SpendingLimit"
        limitEntity.managedObjectClassName = "SpendingLimit"

        var limitProps: [NSAttributeDescription] = []
        for (name, type, isOptional) in [
            ("id", NSAttributeType.UUIDAttributeType, false),
            ("name", NSAttributeType.stringAttributeType, false),
            ("amount", NSAttributeType.doubleAttributeType, false),
            ("category", NSAttributeType.stringAttributeType, true),
            ("month", NSAttributeType.integer16AttributeType, false),
            ("year", NSAttributeType.integer16AttributeType, false),
            ("createdAt", NSAttributeType.dateAttributeType, false),
        ] {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = isOptional
            limitProps.append(attr)
        }
        limitEntity.properties = limitProps

        // --- FinancialGoal Entity ---
        let goalEntity = NSEntityDescription()
        goalEntity.name = "FinancialGoal"
        goalEntity.managedObjectClassName = "FinancialGoal"

        var goalProps: [NSAttributeDescription] = []
        for (name, type, isOptional) in [
            ("id", NSAttributeType.UUIDAttributeType, false),
            ("name", NSAttributeType.stringAttributeType, false),
            ("targetAmount", NSAttributeType.doubleAttributeType, false),
            ("currentAmount", NSAttributeType.doubleAttributeType, false),
            ("deadline", NSAttributeType.dateAttributeType, true),
            ("category", NSAttributeType.stringAttributeType, false),
            ("color", NSAttributeType.stringAttributeType, true),
            ("createdAt", NSAttributeType.dateAttributeType, false),
        ] {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = isOptional
            goalProps.append(attr)
        }
        goalEntity.properties = goalProps

        // --- SalesTarget Entity ---
        let salesEntity = NSEntityDescription()
        salesEntity.name = "SalesTarget"
        salesEntity.managedObjectClassName = "SalesTarget"

        var salesProps: [NSAttributeDescription] = []
        for (name, type, isOptional) in [
            ("id", NSAttributeType.UUIDAttributeType, false),
            ("year", NSAttributeType.integer16AttributeType, false),
            ("month", NSAttributeType.integer16AttributeType, false),
            ("channel", NSAttributeType.stringAttributeType, true),
            ("seller", NSAttributeType.stringAttributeType, true),
            ("targetAmount", NSAttributeType.doubleAttributeType, false),
            ("createdAt", NSAttributeType.dateAttributeType, false),
        ] {
            let attr = NSAttributeDescription()
            attr.name = name
            attr.attributeType = type
            attr.isOptional = isOptional
            salesProps.append(attr)
        }
        salesEntity.properties = salesProps

        model.entities = [transactionEntity, categoryEntity, limitEntity, goalEntity, salesEntity]
        return model
    }()

    // MARK: - Seed Default Categories

    func seedDefaultCategories(context: NSManagedObjectContext) {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.fetchLimit = 1
        guard (try? context.count(for: request)) == 0 else { return }

        let defaults: [(String, String, String, Int16)] = [
            ("Salário", "income", "#10B981", 0),
            ("Freelance", "income", "#3B82F6", 1),
            ("Investimentos", "income", "#8B5CF6", 2),
            ("Alimentação", "expense", "#EF4444", 0),
            ("Transporte", "expense", "#F59E0B", 1),
            ("Moradia", "expense", "#EC4899", 2),
            ("Saúde", "expense", "#14B8A6", 3),
            ("Educação", "expense", "#6366F1", 4),
            ("Lazer", "expense", "#8B5CF6", 5),
            ("Assinaturas", "expense", "#F97316", 6),
        ]
        for (name, type, color, order) in defaults {
            let cat = NSManagedObject(entity: NSEntityDescription.entity(forEntityName: "Category", in: context)!, insertInto: context)
            cat.setValue(UUID(), forKey: "id")
            cat.setValue(name, forKey: "name")
            cat.setValue(type, forKey: "type")
            cat.setValue(color, forKey: "color")
            cat.setValue(order, forKey: "order")
        }
        try? context.save()
    }
}
