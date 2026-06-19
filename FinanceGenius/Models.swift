//
//  Models.swift
//  FinanceGenius
//
//  Core Data NSManagedObject subclasses.
//

import CoreData

// MARK: - Transaction

@objc(Transaction)
class Transaction: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var type: String   // "income" | "expense"
    @NSManaged var title: String
    @NSManaged var amount: Double
    @NSManaged var date: Date
    @NSManaged var status: String // "pending" | "paid"
    @NSManaged var category: String?
    @NSManaged var isFixed: Bool
    @NSManaged var recurrenceId: UUID?
    @NSManaged var notes: String?
    @NSManaged var createdAt: Date
}

// MARK: - Category

@objc(Category)
class Category: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var type: String   // "income" | "expense"
    @NSManaged var color: String?
    @NSManaged var order: Int16
}

// MARK: - SpendingLimit

@objc(SpendingLimit)
class SpendingLimit: NSManagedObject {

    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var amount: Double
    @NSManaged var category: String?
    @NSManaged var month: Int16
    @NSManaged var year: Int16
    @NSManaged var createdAt: Date
}

// MARK: - FinancialGoal

@objc(FinancialGoal)
class FinancialGoal: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var targetAmount: Double
    @NSManaged var currentAmount: Double
    @NSManaged var deadline: Date?
    @NSManaged var category: String  // "savings" | "investment" | "debtPayoff" | "purchase"
    @NSManaged var color: String?
    @NSManaged var createdAt: Date
}

// MARK: - SalesTarget

@objc(SalesTarget)
class SalesTarget: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var year: Int16
    @NSManaged var month: Int16
    @NSManaged var channel: String?
    @NSManaged var seller: String?
    @NSManaged var targetAmount: Double
    @NSManaged var createdAt: Date
}

extension SpendingLimit: Identifiable {}
extension FinancialGoal: Identifiable {}
