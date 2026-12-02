/// Which mice move without pointer acceleration. macOS has one acceleration
/// preference for every pointing device, trackpads included; Clavimo turns
/// acceleration off for mice only, every mouse by default, so trackpads keep
/// it.
public struct PointerAccelerationPolicy: Equatable, Sendable {
    /// Whether mice without a setting of their own move without
    /// acceleration. On unless the configuration turns it off.
    public var allMiceOff: Bool
    /// Mice with a setting of their own: true means no acceleration.
    public var mice: [DeviceID: Bool]

    public init(allMiceOff: Bool = true, mice: [DeviceID: Bool] = [:]) {
        self.allMiceOff = allMiceOff
        self.mice = mice
    }

    public func isOff(_ device: DeviceID) -> Bool {
        mice[device] ?? allMiceOff
    }

    /// Whether any mouse can be changed, so there is something to watch.
    public var changesAnything: Bool {
        allMiceOff || mice.values.contains(true)
    }
}
