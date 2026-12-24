import CoreLocation
import Foundation

/// The 20-byte message sent to the ESP32. Must match `Packet` in the sketch.
enum LocationPacket {
    static func encode(_ location: CLLocation, sequence: UInt16) -> Data {
        var data = Data()

        func append<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        // Rounds and limits a reading so it always fits its field.
        func fit<T: FixedWidthInteger>(_ value: Double, _ type: T.Type) -> T {
            guard value.isFinite else { return 0 }
            return T(min(max(value.rounded(), Double(T.min)), Double(T.max)))
        }

        // iOS reports a negative number when speed or heading is unknown.
        let speedValid = location.speed >= 0
        let headingValid = location.course >= 0

        append(UInt8(1))
        append(UInt8((speedValid ? 1 : 0) | (headingValid ? 2 : 0)))
        append(fit(location.coordinate.latitude * 1e7, Int32.self))
        append(fit(location.coordinate.longitude * 1e7, Int32.self))
        append(fit(speedValid ? location.speed * 100 : 0, UInt16.self))
        append(fit(headingValid ? location.course * 100 : 0, UInt16.self))
        append(fit(location.altitude, Int16.self))
        append(fit(location.horizontalAccuracy * 10, UInt16.self))
        append(sequence)
        return data
    }
}
