import SwiftUI
import UIKit

/// Centralized colors and styling for the app.
enum Theme {
    static let accent = Color(red: 0.102, green: 0.549, blue: 0.361)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let groupedBackground = Color(.systemGroupedBackground)

    /// A distinct accent color for each prayer, evoking its time of day.
    static func color(for salah: Salah) -> Color {
        switch salah {
        case .fajr: return Color(red: 0.30, green: 0.47, blue: 0.69)
        case .dhuhr: return Color(red: 0.95, green: 0.69, blue: 0.23)
        case .asr: return Color(red: 0.93, green: 0.51, blue: 0.20)
        case .maghrib: return Color(red: 0.79, green: 0.34, blue: 0.42)
        case .isha: return Color(red: 0.36, green: 0.34, blue: 0.62)
        }
    }
}
