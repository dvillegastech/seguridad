//
//  LocationService.swift
//  seguridad
//
//  Created by Codex.
//

import Foundation
import CoreLocation

struct SafeZoneConfig {
    let identifier: String
    let latitude: Double
    let longitude: Double
    let radiusMeters: Double
}

final class LocationService: NSObject, CLLocationManagerDelegate {
    var onAuthorizationChange: ((CLAuthorizationStatus) -> Void)?
    var onLocationUpdate: ((CLLocation) -> Void)?
    var onRegionEvent: ((AlertType, CLLocation?) -> Void)?
    var onRegionState: ((CLRegionState) -> Void)?
    var onError: ((Error) -> Void)?

    private let manager = CLLocationManager()
    private var lastLocation: CLLocation?
    private var monitoredIdentifier: String?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 25
        manager.activityType = .otherNavigation
        manager.pausesLocationUpdatesAutomatically = false
    }

    var authorizationStatus: CLAuthorizationStatus {
        manager.authorizationStatus
    }

    func requestAuthorization() {
        manager.requestAlwaysAuthorization()
    }

    func requestOneLocation() {
        manager.requestLocation()
    }

    func startTracking(config: SafeZoneConfig) {
        stopMonitoringExistingRegion()

        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
        manager.startMonitoringSignificantLocationChanges()

        let center = CLLocationCoordinate2D(latitude: config.latitude, longitude: config.longitude)
        let region = CLCircularRegion(center: center, radius: config.radiusMeters, identifier: config.identifier)
        region.notifyOnEntry = true
        region.notifyOnExit = true

        if CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) {
            manager.startMonitoring(for: region)
            manager.requestState(for: region)
            monitoredIdentifier = config.identifier
        }
    }

    func stopTracking() {
        stopMonitoringExistingRegion()
        manager.stopUpdatingLocation()
        manager.stopMonitoringSignificantLocationChanges()
    }

    private func stopMonitoringExistingRegion() {
        if let identifier = monitoredIdentifier {
            for region in manager.monitoredRegions where region.identifier == identifier {
                manager.stopMonitoring(for: region)
            }
            monitoredIdentifier = nil
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onAuthorizationChange?(manager.authorizationStatus)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        lastLocation = location
        onLocationUpdate?(location)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        onError?(error)
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        onRegionEvent?(.enter, lastLocation)
    }

    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        onRegionEvent?(.exit, lastLocation)
    }

    func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        onRegionState?(state)
    }
}
