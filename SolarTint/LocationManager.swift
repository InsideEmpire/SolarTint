import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    // Latitude and longitude exposed to the UI
    @Published var latitude: Double = 31.2304 // Default: Shanghai (prevents issues if there is no signal on site)
    @Published var longitude: Double = 121.4737
    
    override init() {
        super.init()
        manager.delegate = self
        // Hackathon lifesaver: If authorization fails, use default coordinates to ensure the demo doesn't crash!
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.last {
            self.latitude = loc.coordinate.latitude
            self.longitude = loc.coordinate.longitude
        }
    }
}
