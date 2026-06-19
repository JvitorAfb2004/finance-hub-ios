//
//  NotificationManager.swift
//  FinanceGenius
//

import UserNotifications
import UIKit

struct NotificationManager {

    /// Request notification permission (call once on first launch)
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    /// Schedule a notification for a pending transaction on its due date
    static func schedule(for transaction: Transaction) {
        guard transaction.status == "pending" else { return }
        let calendar = Calendar.current
        let dueDate = calendar.startOfDay(for: transaction.date)
        let now = calendar.startOfDay(for: Date())

        // Only schedule for future dates
        guard dueDate >= now else { return }

        // Schedule at 8:00 AM on the due date
        var components = calendar.dateComponents([.year, .month, .day], from: dueDate)
        components.hour = 8
        components.minute = 0

        guard let fireDate = calendar.date(from: components) else { return }

        let content = UNMutableNotificationContent()
        if transaction.type == "income" {
            content.title = "💰 Receita prevista"
            content.body = "\(transaction.title ?? "Transação") de \(transaction.amount.asCurrency) — já recebeu?"
        } else {
            content.title = "💸 Despesa pendente"
            content.body = "\(transaction.title ?? "Transação") de \(transaction.amount.asCurrency) — já pagou?"
        }
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate),
            repeats: false
        )

        let request = UNNotificationRequest(
            identifier: transaction.id.uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request)
    }

    /// Cancel a pending notification (when transaction is paid or deleted)
    static func cancel(for transactionId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [transactionId.uuidString])
    }

    /// Cancel all pending notifications
    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
