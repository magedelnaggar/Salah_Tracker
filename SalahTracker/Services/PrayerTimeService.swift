import Foundation
import CoreLocation
import Adhan

/// Calculates daily prayer times using the Adhan astronomical library.
/// This is the only file that depends on `Adhan`, keeping the rest of the app
/// independent of the calculation engine.
enum PrayerTimeService {

    /// Returns the five prayer times for the given day, location and settings.
    /// Returns an empty dictionary if the calculation cannot be performed.
    static func times(
        for date: Date,
        coordinate: CLLocationCoordinate2D,
        method: CalculationMethodOption,
        madhab: MadhabOption
    ) -> [Salah: Date] {
        let coordinates = Coordinates(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let calendar = Calendar(identifier: .gregorian)
        let components = calendar.dateComponents([.year, .month, .day], from: date)

        var params = adhanMethod(method).params
        params.madhab = adhanMadhab(madhab)

        guard let prayers = PrayerTimes(
            coordinates: coordinates,
            date: components,
            calculationParameters: params
        ) else {
            return [:]
        }

        return [
            .fajr: prayers.fajr,
            .dhuhr: prayers.dhuhr,
            .asr: prayers.asr,
            .maghrib: prayers.maghrib,
            .isha: prayers.isha
        ]
    }

    /// Qibla direction (degrees from true north) for a coordinate.
    static func qiblaDirection(from coordinate: CLLocationCoordinate2D) -> Double {
        let coordinates = Coordinates(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return Qibla(coordinates: coordinates).direction
    }

    // MARK: - Mapping to Adhan types

    private static func adhanMethod(_ method: CalculationMethodOption) -> CalculationMethod {
        switch method {
        case .muslimWorldLeague: return .muslimWorldLeague
        case .egyptian: return .egyptian
        case .karachi: return .karachi
        case .ummAlQura: return .ummAlQura
        case .dubai: return .dubai
        case .moonsighting: return .moonsightingCommittee
        case .northAmerica: return .northAmerica
        case .kuwait: return .kuwait
        case .qatar: return .qatar
        case .singapore: return .singapore
        case .turkey: return .turkey
        case .tehran: return .tehran
        }
    }

    private static func adhanMadhab(_ madhab: MadhabOption) -> Madhab {
        switch madhab {
        case .shafi: return .shafi
        case .hanafi: return .hanafi
        }
    }
}
