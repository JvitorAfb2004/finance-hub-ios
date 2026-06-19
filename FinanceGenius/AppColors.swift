//
//  AppColors.swift
//  FinanceGenius
//

import SwiftUI
import UIKit

extension Color {
    // MARK: - Brand
    static let brandPrimary = Color(hex: "#3B82F6")
    static let brandPrimaryHover = Color(hex: "#2563EB")
    static let brandPrimaryLight = Color.dynamic(light: "#EFF6FF", dark: "#1E3A5F")

    // MARK: - Semantic
    static let semanticSuccess = Color(hex: "#10B981")
    static let semanticSuccessLight = Color.dynamic(light: "#DCFCE7", dark: "#14532D")
    static let semanticDanger = Color(hex: "#EF4444")
    static let semanticDangerLight = Color.dynamic(light: "#FEE2E2", dark: "#7F1D1D")
    static let semanticWarning = Color(hex: "#F59E0B")
    static let semanticWarningLight = Color.dynamic(light: "#FEF3C7", dark: "#78350F")

    // MARK: - Surfaces (dark-mode aware)
    static let appBackground = Color.dynamic(light: "#F8FAFC", dark: "#0B0F19")
    static let appSurface = Color.dynamic(light: "#FFFFFF", dark: "#1E293B")
    static let appBorder = Color.dynamic(light: "#E2E8F0", dark: "#334155")

    // MARK: - Text (dark-mode aware)
    static let textPrimary = Color.dynamic(light: "#0F172A", dark: "#F1F5F9")
    static let textSecondary = Color.dynamic(light: "#475569", dark: "#94A3B8")
    static let textMuted = Color.dynamic(light: "#64748B", dark: "#94A3B8")

    // MARK: - Dynamic Color
    static func dynamic(light: String, dark: String) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(Color(hex: dark))
                : UIColor(Color(hex: light))
        })
    }

    // MARK: - Hex Init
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
