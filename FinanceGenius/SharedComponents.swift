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
