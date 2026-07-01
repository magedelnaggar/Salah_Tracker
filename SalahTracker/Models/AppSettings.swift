import Foundation

/// Prayer-time calculation methods offered in Settings.
/// These mirror the methods supported by the Adhan library.
enum CalculationMethodOption: String, CaseIterable, Identifiable, Codable {
    case muslimWorldLeague
    case egyptian
    case karachi
    case ummAlQura
    case dubai
    case moonsighting
    case northAmerica
    case kuwait
    case qatar
    case singapore
    case turkey
    case tehran

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .muslimWorldLeague: return "Muslim World League"
        case .egyptian: return "Egyptian General Authority"
        case .karachi: return "University of Karachi"
        case .ummAlQura: return "Umm al-Qura (Makkah)"
        case .dubai: return "Dubai"
        case .moonsighting: return "Moonsighting Committee"
        case .northAmerica: return "ISNA (North America)"
        case .kuwait: return "Kuwait"
        case .qatar: return "Qatar"
        case .singapore: return "Singapore"
        case .turkey: return "Turkey (Diyanet)"
        case .tehran: return "Tehran"
        }
    }
}

/// The juristic method used to calculate the Asr prayer time.
enum MadhabOption: String, CaseIterable, Identifiable, Codable {
    case shafi
    case hanafi

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .shafi: return "Shafi'i, Maliki, Hanbali"
        case .hanafi: return "Hanafi"
        }
    }
}
