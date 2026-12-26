import CoreLocation
import Foundation
final class Weather: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var temp: Double?
    private let m = CLLocationManager()
    override init() {
        super.init(); m.delegate = self
        m.requestWhenInUseAuthorization(); m.requestLocation()
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations l: [CLLocation]) {
        if let c = l.last?.coordinate { fetch(c.latitude, c.longitude) }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { fetch(35.4676, -97.5164) }
    func refresh() { m.requestLocation() }
    private func fetch(_ lat: Double, _ lon: Double) {
        let u = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m&temperature_unit=fahrenheit")!
        URLSession.shared.dataTask(with: u) { d, _, _ in
            guard let d = d,
                  let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let c = j["current"] as? [String: Any],
                  let t = c["temperature_2m"] as? Double else { return }
            DispatchQueue.main.async { self.temp = t }
        }.resume()
    }
}
