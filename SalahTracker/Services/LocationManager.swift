import Foundation
import CoreLocation
import Observation

/// Observable wrapper around CoreLocation that publishes the user's coordinate
/// and a human-readable place name. Supports a manually-searched location that
/// overrides GPS.
@Observable
final class LocationManager: NSObject, CLLocationManagerDelegate {

    /// Fallback coordinate (Makkah) used until a real location is available.
    static let fallbackCoordinate = CLLocationCoordinate2D(latitude: 21.4225, longitude: 39.8262)

    private let manager = CLLocationManager()
    private let defaults = UserDefaults.standard

    var coordinate: CLLocationCoordinate2D?
    var authorizationStatus: CLAuthorizationStatus
    var placemarkName: String?
    var heading: CLLocationDirection?

    /// Whether a manually-chosen location is currently active.
    var isManual: Bool {
        didSet { defaults.set(isManual, forKey: Keys.isManual) }
    }
    private(set) var manualCoordinate: CLLocationCoordinate2D?
    private(set) var manualName: String?

    private enum Keys {
        static let isManual = "loc_isManual"
        static let manualLat = "loc_manualLat"
        static let manualLon = "loc_manualLon"
        static let manualName = "loc_manualName"
    }

    /// The best coordinate available: manual override → GPS → Makkah fallback.
    var effectiveCoordinate: CLLocationCoordinate2D {
        Self.resolve(manual: isManual ? manualCoordinate : nil, gps: coordinate, fallback: Self.fallbackCoordinate)
    }

    /// Name to display for the active location.
    var displayName: String? {
        isManual ? manualName : placemarkName
    }

    /// Pure precedence helper (unit-testable).
    static func resolve(
        manual: CLLocationCoordinate2D?,
        gps: CLLocationCoordinate2D?,
        fallback: CLLocationCoordinate2D
    ) -> CLLocationCoordinate2D {
        manual ?? gps ?? fallback
    }

    override init() {
        authorizationStatus = manager.authorizationStatus
        isManual = defaults.bool(forKey: Keys.isManual)
        manualName = defaults.string(forKey: Keys.manualName)
        if defaults.object(forKey: Keys.manualLat) != nil {
            manualCoordinate = CLLocationCoordinate2D(
                latitude: defaults.double(forKey: Keys.manualLat),
                longitude: defaults.double(forKey: Keys.manualLon)
            )
        }
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    /// Requests permission (if needed) and a one-shot GPS update.
    func request() {
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    /// Whether the device has a compass (magnetometer).
    var headingAvailable: Bool { CLLocationManager.headingAvailable() }

    /// Begins compass heading updates (used by the Qibla compass).
    func startHeading() {
        guard CLLocationManager.headingAvailable() else { return }
        manager.headingFilter = 1
        manager.startUpdatingHeading()
    }

    /// Stops compass heading updates.
    func stopHeading() {
        manager.stopUpdatingHeading()
    }

    /// Geocodes a city/place query and switches to manual mode on success.
    @MainActor
    @discardableResult
    func setManualLocation(query: String) async -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        do {
            let placemarks = try await CLGeocoder().geocodeAddressString(trimmed)
            guard let placemark = placemarks.first, let location = placemark.location else { return false }
            let coordinate = location.coordinate
            manualCoordinate = coordinate
            manualName = [placemark.locality ?? placemark.name, placemark.country]
                .compactMap { $0 }
                .joined(separator: ", ")
            defaults.set(coordinate.latitude, forKey: Keys.manualLat)
            defaults.set(coordinate.longitude, forKey: Keys.manualLon)
            defaults.set(manualName, forKey: Keys.manualName)
            isManual = true
            return true
        } catch {
            return false
        }
    }

    /// Switches back to automatic (GPS) location.
    func useAutomaticLocation() {
        isManual = false
        request()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        coordinate = location.coordinate
        reverseGeocode(location)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep the last known coordinate (or the fallback) on failure.
    }

    private func reverseGeocode(_ location: CLLocation) {
        CLGeocoder().reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            guard let placemark = placemarks?.first else { return }
            self?.placemarkName = [placemark.locality, placemark.country]
                .compactMap { $0 }
                .joined(separator: ", ")
        }
    }
}
