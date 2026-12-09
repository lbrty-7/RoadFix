import Foundation
import CoreLocation
import Combine
import OSLog

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var currentLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    // True when the last request couldn't find the phone (no GPS signal,
    // for example), so New Report can say so instead of waiting forever.
    @Published var failedToLocate = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestLocation() {
        failedToLocate = false
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        currentLocation = locations.first?.coordinate
        failedToLocate = false
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Log.location.error("Failed to get location: \(error.localizedDescription, privacy: .public)")
        // Location turned off has its own message, from authorizationStatus.
        if (error as? CLError)?.code != .denied {
            failedToLocate = true
        }
    }
}
