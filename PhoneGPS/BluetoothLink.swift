import Combine
import CoreBluetooth
import CoreLocation

/// Finds the ESP32, stays connected to it, and sends it locations.
final class BluetoothLink: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    enum Status: Equatable {
        case bluetoothOff, notAllowed, searching, connecting, connected
    }

    // These must match the ESP32 sketch.
    static let serviceID = CBUUID(string: "7A1E0001-5C3B-4F0E-9D52-3B8A6E2F4C10")
    static let locationID = CBUUID(string: "7A1E0002-5C3B-4F0E-9D52-3B8A6E2F4C10")

    @Published private(set) var status: Status = .searching
    @Published private(set) var sentCount = 0

    private var central: CBCentralManager!
    private var device: CBPeripheral?
    private var characteristic: CBCharacteristic?
    private var sequence: UInt16 = 0

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func send(_ location: CLLocation) {
        guard let device, let characteristic, device.canSendWriteWithoutResponse else { return }
        device.writeValue(LocationPacket.encode(location, sequence: sequence),
                          for: characteristic, type: .withoutResponse)
        sequence &+= 1
        sentCount += 1
    }

    private func search() {
        characteristic = nil
        device = nil
        status = .searching
        central.scanForPeripherals(withServices: [Self.serviceID])
    }

    // MARK: Connection

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            search()
        case .unauthorized:
            characteristic = nil
            status = .notAllowed
        case .poweredOff, .unsupported:
            characteristic = nil
            status = .bluetoothOff
        default:
            characteristic = nil   // starting up; another update follows
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard device == nil else { return }
        device = peripheral
        peripheral.delegate = self
        central.stopScan()
        status = .connecting
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([Self.serviceID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        search()
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        // This request has no time limit: iOS reconnects when the ESP32 is back in range.
        characteristic = nil
        guard central.state == .poweredOn else { return }
        status = .connecting
        central.connect(peripheral)
    }

    // MARK: Setup after connecting

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let service = peripheral.services?.first(where: { $0.uuid == Self.serviceID }) else {
            central.cancelPeripheralConnection(peripheral)
            return
        }
        peripheral.discoverCharacteristics([Self.locationID], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard let found = service.characteristics?.first(where: { $0.uuid == Self.locationID }) else {
            central.cancelPeripheralConnection(peripheral)
            return
        }
        characteristic = found
        status = .connected
    }
}
