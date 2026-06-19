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
