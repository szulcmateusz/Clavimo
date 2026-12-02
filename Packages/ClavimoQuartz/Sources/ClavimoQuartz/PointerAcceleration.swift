import ClavimoCore
import Foundation
import IOKit.hid

/// Turns pointer acceleration off for chosen mice only.
///
/// macOS keeps one acceleration preference for every pointing device, so
/// turning it off in System Settings also slows down the trackpad. Each mouse
/// service, however, keeps its own acceleration value. Clavimo sets that
/// value to -1 (no acceleration) on the chosen mice, leaves trackpads and
/// other mice alone, sets it again when macOS rewrites it (for example after
/// the speed slider moves or the mouse reconnects), and gives every mouse
/// back the system value when it stops.
public final class PointerAcceleration: @unchecked Sendable {
    /// The value that means "no acceleration": -1.0 in 16.16 fixed point,
    /// what macOS itself writes for a scaling of -1. Any negative value
    /// turns acceleration off.
    static let off = -65536
    private static let keys = ["HIDMouseAcceleration", "HIDPointerAcceleration"]

    private let lock = NSLock()
    private var devices: Set<DeviceID> = []
    /// Mice Clavimo changed, so only those are given the system value back.
    private var changed: Set<DeviceID> = []

    public init() {}

    /// The mice to keep without acceleration; an empty set restores all.
    public func apply(_ devices: Set<DeviceID>) {
        lock.lock()
        defer { lock.unlock() }
        let released = changed.subtracting(devices)
        self.devices = devices
        Self.withMice { mice in
            for (service, device) in mice {
                if devices.contains(device) {
                    // Remembered even when it was already off, so stopping
                    // always gives it the system value back.
                    changed.insert(device)
                    if !Self.isOff(service) { _ = Self.set(service, Self.off) }
                } else if released.contains(device) {
                    _ = Self.set(service, Self.systemValue)
                }
            }
        }
        changed.subtract(released)
    }

    /// Sets the chosen mice again if macOS has rewritten them. Cheap enough
    /// to call every few seconds while any mouse is chosen.
    public func refresh() {
        lock.lock()
        let devices = devices
        lock.unlock()
        guard !devices.isEmpty else { return }
        apply(devices)
    }

    /// Gives every changed mouse the system value back.
    public func stop() {
        apply([])
    }

    /// Mice connected now, and whether each one has acceleration off.
    public static func status() -> [(device: DeviceID, name: String, off: Bool)] {
        var result: [(DeviceID, String, Bool)] = []
        withMice { mice in
            // A mouse can have more than one service; list it once.
            for (service, device) in mice where !result.contains(where: { $0.0 == device }) {
                let name = IOHIDServiceClientCopyProperty(service, kIOHIDProductKey as CFString) as? String ?? "Mouse"
                result.append((device, name, isOff(service)))
            }
        }
        return result
    }

    /// The acceleration macOS uses for mice, in its 16.16 fixed-point form.
    static var systemValue: Int {
        let scaling = CFPreferencesCopyAppValue("com.apple.mouse.scaling" as CFString, kCFPreferencesAnyApplication) as? Double ?? 0.6875
        return scaling < 0 ? off : Int((scaling * 65536).rounded())
    }

    // MARK: - HID services

    /// Mouse services (not trackpads) with their device IDs. The client
    /// stays alive while the services are used.
    private static func withMice(_ body: ([(IOHIDServiceClient, DeviceID)]) -> Void) {
        let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        withExtendedLifetime(client) {
            let services = (IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient]) ?? []
            let mice: [(IOHIDServiceClient, DeviceID)] = services.compactMap { service in
                guard IOHIDServiceClientCopyProperty(service, "HIDPointerAccelerationType" as CFString) as? String == "HIDMouseAcceleration",
                      let vendor = IOHIDServiceClientCopyProperty(service, kIOHIDVendorIDKey as CFString) as? Int,
                      let product = IOHIDServiceClientCopyProperty(service, kIOHIDProductIDKey as CFString) as? Int else { return nil }
                return (service, DeviceID(vendorID: vendor, productID: product))
            }
            body(mice)
        }
    }

    private static func isOff(_ service: IOHIDServiceClient) -> Bool {
        (IOHIDServiceClientCopyProperty(service, keys[0] as CFString) as? Int).map { $0 < 0 } ?? false
    }

    private static func set(_ service: IOHIDServiceClient, _ value: Int) -> Bool {
        keys.reduce(true) { ok, key in IOHIDServiceClientSetProperty(service, key as CFString, NSNumber(value: value)) && ok }
    }
}
