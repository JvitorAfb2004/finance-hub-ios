# FinanceGenius iOS — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a SwiftUI iOS app with 7 financial management modules using Core Data for local persistence, MVVM architecture, and a design system inspired by Genius Finance web.

**Architecture:** SwiftUI views use `@FetchRequest` for reads and ViewModel classes for write operations. Core Data stack initialized in the app entry point and passed via environment. TabView with 5 tabs providing navigation between modules.

**Tech Stack:** Swift 5.9, SwiftUI, Core Data, Swift Charts, iOS 17+

## Global Constraints

- iOS 17.0 minimum deployment target
- SwiftUI lifecycle (no UIKit AppDelegate)
- Core Data for persistence (no .xcdatamodeld — programmatic NSManagedObjectModel)
- All text in Portuguese (Brazilian)
- Currency format BRL (pt-BR locale)
- SF Symbols for icons
- No external dependencies (only Apple frameworks)

---

### Task 0: Setup — Add files to Xcode project

**Files:**
- Modify: `FinanceGenius.xcodeproj/project.pbxproj`

**Before any task**, write and run this helper to register new files in the Xcode project. The helper is reused by every task below.

**Interfaces:**
- Consumes: file paths of new `.swift` files to add
- Produces: updated `project.pbxproj` with new PBXBuildFile + PBXFileReference entries

- [ ] **Step 1: Write the pbxproj helper script**

Write `/Users/joaovitor/Desktop/Projetos/FinanceGenius/scripts/add-to-project.sh`:

```bash
#!/bin/bash
# add-to-project.sh — Adds .swift files to the FinanceGenius Xcode project
# Usage: ./scripts/add-to-project.sh <file1.swift> [file2.swift ...]

PROJECT_FILE="FinanceGenius.xcodeproj/project.pbxproj"
SOURCE_DIR="FinanceGenius"

for FILE in "$@"; do
    FILENAME=$(basename "$FILE")
    RELPATH="$SOURCE_DIR/$FILE"
    
    # Skip if already in project
    if grep -q "$FILENAME" "$PROJECT_FILE" 2>/dev/null; then
        echo "SKIP: $FILENAME already in project"
        continue
    fi
    
    echo "ADD: $FILENAME"
    
    # Generate UUIDs for the new file references
    FILE_UUID=$(uuidgen | tr '[:upper:]' '[:lower:]' | tr -d '-')
    BUILD_UUID=$(uuidgen | tr '[:upper:]' '[:lower:]' | tr -d '-')
    
    # Determine group
    GROUP="2B7469822FE5C9E800EA5AF9"  # Main FinanceGenius group
    
    # Add PBXFileReference (insert before end of section)
    FILE_REF="\t\t$FILE_UUID /* $FILENAME */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = $FILENAME; sourceTree = \"<group>\"; };\n"
    
    # Find the PBXFileReference section end marker and insert before it
    sed -i '' "s|/\* End PBXFileReference section \*/|$FILE_REF/* End PBXFileReference section */|" "$PROJECT_FILE"
    
    # Add PBXBuildFile (insert before end of section)
    BUILD_REF="\t\t$BUILD_UUID /* $FILENAME in Sources */ = {isa = PBXBuildFile; fileRef = $FILE_UUID /* $FILENAME */; };\n"
    sed -i '' "s|/\* End PBXBuildFile section \*/|$BUILD_REF/* End PBXBuildFile section */|" "$PROJECT_FILE"
    
    # Add file to main group's children
    GROUP_REF="\t\t$FILE_UUID /* $FILENAME */,\n"
    sed -i '' "s|$GROUP \*/\* FinanceGenius \*/ = {|$GROUP /* FinanceGenius */ = {|" "$PROJECT_FILE"
    sed -i '' "/$GROUP = {/,/};/ {
        s|children = (|children = (\n$GROUP_REF|
    }" "$PROJECT_FILE"
    
    # Add to Sources build phase
    SOURCES_BUILD_PHASE="2B74698D2FE5C9E800EA5AF9"
    BUILD_FILE_REF="\t\t$BUILD_UUID /* $FILENAME in Sources */,\n"
    
    # Find the Sources build phase and add the file
    sed -i '' "/$SOURCES_BUILD_PHASE = {/,/};/ {
        s|files = (|files = (\n$BUILD_FILE_REF|
    }" "$PROJECT_FILE"
    
    echo "ADDED: $FILENAME (ref: $FILE_UUID, build: $BUILD_UUID)"
done

echo "Done. Project file updated."
```

- [ ] **Step 2: Make helper executable**

```bash
chmod +x scripts/add-to-project.sh
```

**Note:** This script is reused by every subsequent task to register new files.

---

### Task 1: Core Data Stack + Data Models

**Files:**
- Create: `FinanceGenius/PersistenceController.swift`
- Create: `FinanceGenius/Models.swift`
- Modify: `FinanceGenius/FinanceGeniusApp.swift`

- [ ] **Step 1: Create PersistenceController.swift**

```swift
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
            ("month", NSAttributeType.integer16AttributeType, true),
            ("year", NSAttributeType.integer16AttributeType, true),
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
```

- [ ] **Step 2: Create Models.swift**

```swift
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
```

- [ ] **Step 3: Modify FinanceGeniusApp.swift**

Replace the existing file:

```swift
//
//  FinanceGeniusApp.swift
//  FinanceGenius
//

import SwiftUI

@main
struct FinanceGeniusApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
```

- [ ] **Step 4: Register files in Xcode project**

```bash
./scripts/add-to-project.sh PersistenceController.swift Models.swift
```

- [ ] **Step 5: Build to verify**

```bash
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO
```
Expected: BUILD SUCCEEDED

---

### Task 2: Design System + Utilities + Shared Components

**Files:**
- Create: `FinanceGenius/AppColors.swift`
- Create: `FinanceGenius/Formatters.swift`
- Create: `FinanceGenius/SharedComponents.swift`

- [ ] **Step 1: Create AppColors.swift**

```swift
//
//  AppColors.swift
//  FinanceGenius
//

import SwiftUI

extension Color {
    // Brand
    static let brandPrimary = Color(hex: "#3B82F6")
    static let brandPrimaryHover = Color(hex: "#2563EB")
    static let brandPrimaryLight = Color(hex: "#EFF6FF")

    // Semantic
    static let semanticSuccess = Color(hex: "#10B981")
    static let semanticSuccessLight = Color(hex: "#DCFCE7")
    static let semanticDanger = Color(hex: "#EF4444")
    static let semanticDangerLight = Color(hex: "#FEE2E2")
    static let semanticWarning = Color(hex: "#F59E0B")
    static let semanticWarningLight = Color(hex: "#FEF3C7")

    // Surfaces
    static let appBackground = Color(hex: "#F8FAFC")
    static let appSurface = Color(hex: "#FFFFFF")
    static let appBorder = Color(hex: "#E2E8F0")

    // Text
    static let textPrimary = Color(hex: "#0F172A")
    static let textSecondary = Color(hex: "#475569")
    static let textMuted = Color(hex: "#64748B")

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
```

- [ ] **Step 2: Create Formatters.swift**

```swift
//
//  Formatters.swift
//  FinanceGenius
//

import Foundation

enum AppFormatters {
    static let currency: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.locale = Locale(identifier: "pt_BR")
        f.currencySymbol = "R$"
        return f
    }()

    static let shortDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "dd/MM/yyyy"
        return f
    }()

    static let monthYear: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "MMMM yyyy"
        return f
    }()

    static let monthName: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "MMM"
        return f
    }()

    static func formatCurrency(_ value: Double) -> String {
        currency.string(from: NSNumber(value: value)) ?? "R$ 0,00"
    }

    static func formatShortDate(_ date: Date) -> String {
        shortDate.string(from: date)
    }

    static func formatMonthYear(_ date: Date) -> String {
        monthYear.string(from: date).capitalized
    }
}

extension Date {
    var startOfMonth: Date {
        Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: self))!
    }

    var endOfMonth: Date {
        Calendar.current.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!
    }

    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
}

extension Double {
    var asCurrency: String {
        AppFormatters.formatCurrency(self)
    }
}
```

- [ ] **Step 3: Create SharedComponents.swift**

```swift
//
//  SharedComponents.swift
//  FinanceGenius
//

import SwiftUI

// MARK: - Metric Card

struct MetricCardView: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    var isPositive: Bool? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(color)
                    .padding(6)
                    .background(color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                Spacer()
            }
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.textPrimary)
            Text(title)
                .font(.caption)
                .foregroundColor(.textSecondary)
        }
        .padding()
        .background(Color.appSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Progress Bar

struct ProgressBarView: View {
    let progress: Double // 0.0 to 1.0
    var color: Color = .brandPrimary
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(Color.appBorder)
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(color)
                    .frame(width: geo.size.width * min(max(progress, 0), 1))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Empty State

struct EmptyStateView: View {
    let icon: String
    let title: String
    var message: String? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(.textMuted)
            Text(title)
                .font(.headline)
                .foregroundColor(.textSecondary)
            if let message = message {
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.textMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Section Header

struct SectionHeaderView: View {
    let title: String
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
                .foregroundColor(.textPrimary)
            Spacer()
            if let actionLabel = actionLabel {
                Button(actionLabel) { action?() }
                    .font(.subheadline)
                    .foregroundColor(.brandPrimary)
            }
        }
    }
}

// MARK: - Transaction Row

struct TransactionRowView: View {
    let title: String
    let amount: Double
    let type: String
    let category: String?
    let status: String
    let date: Date

    var body: some View {
        HStack(spacing: 12) {
            // Category icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(type == "income" ? Color.semanticSuccessLight : Color.semanticDangerLight)
                    .frame(width: 40, height: 40)
                Image(systemName: type == "income" ? "arrow.down" : "arrow.up")
                    .font(.caption)
                    .foregroundColor(type == "income" ? .semanticSuccess : .semanticDanger)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.textPrimary)
                if let category = category {
                    Text(category)
                        .font(.caption)
                        .foregroundColor(.textMuted)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(amount.asCurrency)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(type == "income" ? .semanticSuccess : .semanticDanger)

                HStack(spacing: 4) {
                    if status == "pending" {
                        Circle()
                            .fill(Color.semanticWarning)
                            .frame(width: 6, height: 6)
                    }
                    Text(status == "paid" ? "Pago" : "Pendente")
                        .font(.caption2)
                        .foregroundColor(.textMuted)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
```

- [ ] **Step 4: Register files**

```bash
./scripts/add-to-project.sh AppColors.swift Formatters.swift SharedComponents.swift
```

- [ ] **Step 5: Build**

```bash
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO | grep -E "error:|BUILD"
```
Expected: BUILD SUCCEEDED

---

### Task 3: Tab Navigation + ContentView + Settings

**Files:**
- Modify: `FinanceGenius/ContentView.swift` — becomes MainTabView
- Create: `FinanceGenius/SettingsView.swift`

- [ ] **Step 1: Rewrite ContentView.swift as MainTabView**

```swift
//
//  ContentView.swift
//  FinanceGenius
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Início", systemImage: "house")
                }
                .tag(0)

            TransactionsView()
                .tabItem {
                    Label("Transações", systemImage: "arrow.left.arrow.right")
                }
                .tag(1)

            FixedMonthlyView()
                .tabItem {
                    Label("Recorrentes", systemImage: "repeat")
                }
                .tag(2)

            PlanningView()
                .tabItem {
                    Label("Planejamento", systemImage: "target")
                }
                .tag(3)

            SettingsView()
                .tabItem {
                    Label("Ajustes", systemImage: "gear")
                }
                .tag(4)
        }
        .tint(.brandPrimary)
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
```

- [ ] **Step 2: Create SettingsView.swift**

```swift
//
//  SettingsView.swift
//  FinanceGenius
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("notifications_enabled") private var notificationsEnabled = true
    @AppStorage("currency_symbol") private var currencySymbol = "BRL"

    var body: some View {
        NavigationStack {
            List {
                Section("Preferências") {
                    Toggle(isOn: $notificationsEnabled) {
                        Label("Notificações", systemImage: "bell")
                    }

                    Picker(selection: $currencySymbol) {
                        Text("BRL (R$)").tag("BRL")
                        Text("USD ($)").tag("USD")
                    } label: {
                        Label("Moeda", systemImage: "dollarsign")
                    }
                }

                Section("Sobre") {
                    HStack {
                        Text("Versão")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.textSecondary)
                    }
                    HStack {
                        Text("App")
                        Spacer()
                        Text("FinanceGenius")
                            .foregroundColor(.textSecondary)
                    }
                }
            }
            .navigationTitle("Ajustes")
            .scrollContentBackground(.hidden)
            .background(Color.appBackground)
        }
    }
}

#Preview {
    SettingsView()
}
```

- [ ] **Step 3: Register and build**

```bash
./scripts/add-to-project.sh SettingsView.swift
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO | grep -E "error:|BUILD"
```
Expected: BUILD SUCCEEDED (may warn about missing DashboardView etc. — that's fine, they come next)

---

### Task 4: Dashboard Module

**Files:**
- Create: `FinanceGenius/DashboardView.swift`

This view shows metrics cards, a chart, recent transactions, and alerts.

- [ ] **Step 1: Create DashboardView.swift**

```swift
//
//  DashboardView.swift
//  FinanceGenius
//

import SwiftUI
import CoreData
import Charts

struct DashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext

    // Current month transactions
    @FetchRequest(
        sortDescriptors: [SortDescriptor(\.date, order: .reverse)],
        predicate: NSPredicate(format: "date >= %@ AND date <= %@",
                               argumentArray: [Date().startOfMonth, Date().endOfMonth])
    ) private var monthTransactions: FetchedResults<Transaction>

    @FetchRequest(sortDescriptors: [SortDescriptor(\.createdAt, order: .reverse)])
    private var limits: FetchedResults<SpendingLimit>

    let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    headerView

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
                                .foregroundStyle(.semanticSuccess)
                                .position(by: .value("Tipo", "Receitas"))

                                BarMark(
                                    x: .value("Mês", item.monthLabel),
                                    y: .value("Valor", item.expense)
                                )
                                .foregroundStyle(.semanticDanger)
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
        let now = Date()
        var result: [(Date, String, Double, Double)] = []
        for i in (0..<6).reversed() {
            if let month = calendar.date(byAdding: .month, value: -i, to: now) {
                let start = month.startOfMonth
                let end = month.endOfMonth
                let income = monthTransactions
                    .filter { $0.type == "income" && $0.status == "paid" && $0.date >= start && $0.date <= end }
                    .reduce(0) { $0 + $1.amount }
                let expense = monthTransactions
                    .filter { $0.type == "expense" && $0.status == "paid" && $0.date >= start && $0.date <= end }
                    .reduce(0) { $0 + $1.amount }
                let label = AppFormatters.monthName.string(from: month).capitalized
                result.append((month, label, income, expense))
            }
        }
        return result
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Olá!")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.textPrimary)
            Text(AppFormatters.formatMonthYear(Date()))
                .font(.subheadline)
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
                // Will navigate to transactions tab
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

#Preview {
    DashboardView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
```

- [ ] **Step 2: Register and build**

```bash
./scripts/add-to-project.sh DashboardView.swift
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO | grep -E "error:|BUILD"
```
Expected: BUILD SUCCEEDED

---

### Task 5: Transactions Module + Calendar

**Files:**
- Create: `FinanceGenius/TransactionsView.swift`
- Create: `FinanceGenius/CalendarView.swift`

- [ ] **Step 1: Create TransactionsView.swift**

```swift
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
                tx.title.localizedCaseInsensitiveContains(searchText)
            let matchesType = filterType == nil || tx.type == filterType
            return matchesSearch && matchesType
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Segmented control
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

#Preview {
    TransactionsView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
```

- [ ] **Step 2: Create CalendarView.swift**

```swift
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
            // Month navigation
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

            // Weekday headers
            HStack {
                ForEach(["Dom", "Seg", "Ter", "Qua", "Qui", "Sex", "Sáb"], id: \.self) { day in
                    Text(day)
                        .font(.caption2)
                        .foregroundColor(.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal)

            // Calendar grid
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

            // Selected day transactions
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

#Preview {
    CalendarView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
```

- [ ] **Step 3: Register and build**

```bash
./scripts/add-to-project.sh TransactionsView.swift CalendarView.swift
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO | grep -E "error:|BUILD"
```
Expected: BUILD SUCCEEDED

---

### Task 6: Fixed Monthly Module

**Files:**
- Create: `FinanceGenius/FixedMonthlyView.swift`

- [ ] **Step 1: Create FixedMonthlyView.swift**

```swift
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
                TransactionModalView(isPresented: $showAddModal)
            }
        }
    }

    private func nextDueDate(for tx: Transaction) -> Date {
        // Calculate next occurrence based on original date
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
        // Next month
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

#Preview {
    FixedMonthlyView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
```

- [ ] **Step 2: Register and build**

```bash
./scripts/add-to-project.sh FixedMonthlyView.swift
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO | grep -E "error:|BUILD"
```
Expected: BUILD SUCCEEDED

---

### Task 7: Planning Module (Limits + Goals + Sales Targets)

**Files:**
- Create: `FinanceGenius/PlanningView.swift`

- [ ] **Step 1: Create PlanningView.swift**

```swift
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

#Preview {
    PlanningView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
```

- [ ] **Step 2: Register and build**

```bash
./scripts/add-to-project.sh PlanningView.swift
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO | grep -E "error:|BUILD"
```
Expected: BUILD SUCCEEDED

---

### Task 8: Final Verification + Xcode Project Integration

**Files:**
- Verify: all files are properly referenced in pbxproj
- Verify: full build succeeds
- Verify: Core Data model compiles with all entities

- [ ] **Step 1: Full build**

```bash
xcodebuild -project FinanceGenius.xcodeproj -scheme FinanceGenius -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' build CODE_SIGNING_ALLOWED=NO 2>&1
```
Expected: BUILD SUCCEEDED with 0 errors

- [ ] **Step 2: Verify all files in pbxproj**

```bash
for file in PersistenceController.swift Models.swift AppColors.swift Formatters.swift SharedComponents.swift SettingsView.swift DashboardView.swift TransactionsView.swift CalendarView.swift FixedMonthlyView.swift PlanningView.swift; do
  if grep -q "$file" FinanceGenius.xcodeproj/project.pbxproj; then
    echo "✅ $file"
  else
    echo "❌ $file MISSING"
  fi
done
```
Expected: All 11 files show ✅

- [ ] **Step 3: Commit**

```bash
git add -A && git commit -m "feat: initial FinanceGenius iOS app with 7 modules

- SwiftUI + Core Data + MVVM architecture
- Dashboard with metrics, charts, and alerts
- Transactions list with search, filters, and calendar view
- Fixed monthly recurring transactions
- Planning module (spending limits, financial goals, sales targets)
- Settings with preferences
- Design system inspired by Genius Finance"
```
