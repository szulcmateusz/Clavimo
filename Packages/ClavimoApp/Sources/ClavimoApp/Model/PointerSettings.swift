import ClavimoCore
import Foundation

/// Device settings for mouse pointer acceleration. Every mouse moves
/// without acceleration unless a setting says otherwise: one for every mouse
/// (no vendorId and productId) and one per mouse for exceptions. They are
/// set in Mouse & Scrolling, not in the rules list.
enum PointerSettings {
    /// `device` nil means every mouse.
    static func make(id: String, name: String, profileID: String, device: DeviceID?, off: Bool) -> JSONValue {
        var scope: [String: JSONValue] = ["deviceClass": .string("mouse")]
        if let device {
            scope["vendorId"] = .string(hex(device.vendorID))
            scope["productId"] = .string(hex(device.productID))
        }
        return .object([
            "id": .string(id), "name": .string(name), "enabled": .bool(true),
            "profileId": .string(profileID), "priority": .number(50),
            "scope": .object(scope),
            "pointer": .object(["accelerationMode": .string(off ? "disabled" : "system")]),
        ])
    }

    /// Whether the setting is a pointer setting rather than scrolling.
    static func isPointer(_ setting: JSONValue) -> Bool {
        setting["pointer"] != nil && setting["scrolling"] == nil
    }

    /// What a pointer setting is for: `.some(nil)` for every mouse,
    /// `.some(device)` for one mouse, nil when it is not a pointer setting.
    static func target(_ setting: JSONValue) -> DeviceID?? {
        guard isPointer(setting), setting["scope"]?["deviceClass"]?.string == "mouse" else { return nil }
        let vendor = setting["scope"]?["vendorId"]?.string.flatMap(number)
        let product = setting["scope"]?["productId"]?.string.flatMap(number)
        if let vendor, let product { return .some(DeviceID(vendorID: vendor, productID: product)) }
        return .some(nil)
    }

    static func hex(_ value: Int) -> String { String(format: "0x%04X", value) }

    private static func number(_ text: String) -> Int? {
        text.lowercased().hasPrefix("0x") ? Int(text.dropFirst(2), radix: 16) : nil
    }
}
