import Combine
import CoreLocation

/// Reads the phone's GPS. Runs only while the ESP32 is connected, to save battery.
final class LocationSource: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var location: CLLocation?
    @Published private(set) var problem: String?

    var onLocation: ((CLLocation) -> Void)?

    private let manager = CLLocationManager()
    private var wanted = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
    }

    func requestPermission() {
        if manager.authorizationStatus == .notDetermined {
            // "Always" lets GPS restart when the ESP32 reconnects while the app is in the background.
            manager.requestAlwaysAuthorization()
        }
    }

    func setRunning(_ run: Bool) {
        wanted = run
        update()
    }

    private func update() {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            problem = manager.accuracyAuthorization == .reducedAccuracy
                ? "Turn on Precise Location for Phone GPS in Settings." : nil
            if wanted { manager.startUpdatingLocation() } else { manager.stopUpdatingLocation() }
        case .denied, .restricted:
            problem = "Allow location for Phone GPS in Settings."
            manager.stopUpdatingLocation()
        default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        update()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard wanted, let latest = locations.last,
              latest.horizontalAccuracy >= 0,
              abs(latest.timestamp.timeIntervalSinceNow) < 5 else { return }
        location = latest
        onLocation?(latest)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Temporary signal loss; iOS keeps trying by itself.
    }
}
