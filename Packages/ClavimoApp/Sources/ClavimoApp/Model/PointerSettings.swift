import ClavimoCore
import Foundation

/// Device settings that turn pointer acceleration off for one mouse. They
/// live in `deviceSettings` with the mouse's vendor and product IDs and are
/// set in Mouse & Scrolling, not in the rules list.
enum PointerSettings {
    static func make(id: String, name: String, profileID: String, device: DeviceID) -> JSONValue {
        .object([
            "id": .string(id), "name": .string(name), "enabled": .bool(true),
            "profileId": .string(profileID), "priority": .number(50),
            "scope": .object([
                "deviceClass": .string("mouse"),
                "vendorId": .string(hex(device.vendorID)), "productId": .string(hex(device.productID)),
            ]),
            "pointer": .object(["accelerationMode": .string("disabled")]),
        ])
    }

    /// Whether the setting is a pointer setting rather than scrolling.
    static func isPointer(_ setting: JSONValue) -> Bool {
        setting["pointer"] != nil && setting["scrolling"] == nil
    }

    /// The mouse an enabled "no acceleration" setting is for.
    static func device(_ setting: JSONValue) -> DeviceID? {
        guard isPointer(setting), setting["enabled"] == .bool(true),
              setting["pointer"]?["accelerationMode"]?.string == "disabled",
              let vendor = setting["scope"]?["vendorId"]?.string.flatMap(number),
              let product = setting["scope"]?["productId"]?.string.flatMap(number) else { return nil }
        return DeviceID(vendorID: vendor, productID: product)
    }

    static func hex(_ value: Int) -> String { String(format: "0x%04X", value) }

    private static func number(_ text: String) -> Int? {
        text.lowercased().hasPrefix("0x") ? Int(text.dropFirst(2), radix: 16) : nil
    }
}
