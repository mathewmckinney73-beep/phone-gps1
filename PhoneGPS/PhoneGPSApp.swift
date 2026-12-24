import SwiftUI

@main
struct PhoneGPSApp: App {
    @StateObject private var link = BluetoothLink()
    @StateObject private var gps = LocationSource()

    var body: some Scene {
        WindowGroup {
            ContentView(link: link, gps: gps)
        }
    }
}
