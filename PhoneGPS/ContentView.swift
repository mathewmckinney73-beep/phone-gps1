import CoreLocation
import SwiftUI

struct ContentView: View {
    @ObservedObject var link: BluetoothLink
    @ObservedObject var gps: LocationSource

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label(statusText, systemImage: statusIcon)
                        .foregroundStyle(link.status == .connected ? Color.green : Color.primary)
                    if let problem = gps.problem {
                        Label(problem, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                    if gps.problem != nil || link.status == .notAllowed,
                       let url = URL(string: UIApplication.openSettingsURLString) {
                        Link("Open Settings", destination: url)
                    }
                }
                if let here = gps.location {
                    Section("Last sent location") {
                        row("Speed", here.speed >= 0 ? "\(Int((here.speed * 2.236936).rounded())) mph" : "Unknown")
                        row("Heading", here.course >= 0 ? "\(Int(here.course))°" : "Unknown")
                        row("Latitude", String(format: "%.5f", here.coordinate.latitude))
                        row("Longitude", String(format: "%.5f", here.coordinate.longitude))
                        row("Accuracy", "\(Int((here.horizontalAccuracy * 3.28084).rounded())) ft")
                        row("Updates sent", "\(link.sentCount)")
                    }
                }
            }
            .navigationTitle("Phone GPS")
        }
        .onAppear {
            gps.onLocation = { [weak link] in link?.send($0) }
            gps.requestPermission()
            gps.setRunning(link.status == .connected)
        }
        .onReceive(link.$status) { gps.setRunning($0 == .connected) }
    }

    private func row(_ name: String, _ value: String) -> some View {
        LabeledContent(name) { Text(value).monospacedDigit() }
    }

    private var statusText: String {
        switch link.status {
        case .bluetoothOff: return "Turn on Bluetooth"
        case .notAllowed: return "Allow Bluetooth in Settings"
        case .searching: return "Looking for the ESP32"
        case .connecting: return "Connecting to the ESP32"
        case .connected: return "Connected to the ESP32"
        }
    }

    private var statusIcon: String {
        link.status == .connected ? "checkmark.circle.fill" : "antenna.radiowaves.left.and.right"
    }
}
