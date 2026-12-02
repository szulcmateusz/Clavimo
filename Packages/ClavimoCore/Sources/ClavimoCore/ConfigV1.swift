import Foundation

/// A minimal JSON value, used to read rule triggers and actions whose
/// shape depends on their `kind` without accepting unchecked `Any`.
public enum JSONValue: Codable, Equatable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case let .string(value): try container.encode(value)
        case let .number(value):
            // Whole numbers are written without a fractional part so that
            // saved files stay valid against integer schema fields.
            if value.rounded() == value, abs(value) < 9e15 { try container.encode(Int64(value)) } else { try container.encode(value) }
        case let .bool(value): try container.encode(value)
        case let .object(value): try container.encode(value)
        case let .array(value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }

    public subscript(key: String) -> JSONValue? {
        if case let .object(object) = self { return object[key] }
        return nil
    }

    public var string: String? {
        if case let .string(value) = self { return value }
        return nil
    }

    public var int: Int? {
        if case let .number(value) = self, value.rounded() == value, abs(value) <= 1e9 { return Int(value) }
        return nil
    }

    public var number: Double? {
        if case let .number(value) = self { return value }
        return nil
    }

    public var array: [JSONValue]? {
        if case let .array(value) = self { return value }
        return nil
    }
}

/// The draft v1 configuration document (`schema/config-v1.schema.json`).
public struct ConfigDocument: Codable, Equatable, Sendable {
    public struct Engine: Codable, Equatable, Sendable {
        public var enabledOnLaunch: Bool
        public var failOpen: Bool

        public init(enabledOnLaunch: Bool, failOpen: Bool = true) {
            self.enabledOnLaunch = enabledOnLaunch
            self.failOpen = failOpen
        }
    }

    public struct Profile: Codable, Equatable, Sendable {
        public var id: String
        public var name: String
        public var inherits: String?

        public init(id: String, name: String, inherits: String? = nil) {
            self.id = id
            self.name = name
            self.inherits = inherits
        }

        enum CodingKeys: String, CodingKey { case id, name, inherits }

        public func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encode(name, forKey: .name)
            // The schema requires the key, with null for no parent.
            try container.encode(inherits, forKey: .inherits)
        }
    }

    public struct Behavior: Codable, Equatable, Sendable {
        public var consumeTrigger: Bool
        public var fireOn: String
        public var `repeat`: String
        public var leaderPolicy: String?
        public var leaderWindowMs: Int?
        public var repeatCooldownMs: Int?
        public var allowProtectedButton: Bool?

        public init(
            consumeTrigger: Bool,
            fireOn: String,
            repeat: String,
            leaderPolicy: String? = nil,
            leaderWindowMs: Int? = nil,
            repeatCooldownMs: Int? = nil,
            allowProtectedButton: Bool? = nil
        ) {
            self.consumeTrigger = consumeTrigger
            self.fireOn = fireOn
            self.repeat = `repeat`
            self.leaderPolicy = leaderPolicy
            self.leaderWindowMs = leaderWindowMs
            self.repeatCooldownMs = repeatCooldownMs
            self.allowProtectedButton = allowProtectedButton
        }
    }

    public struct Rule: Codable, Equatable, Sendable {
        public var id: String
        public var name: String
        public var enabled: Bool
        public var priority: Int
        public var profileId: String
        public var trigger: JSONValue
        public var conditions: [JSONValue]
        public var action: JSONValue
        public var behavior: Behavior
        public var ui: JSONValue

        public init(
            id: String, name: String, enabled: Bool, priority: Int, profileId: String,
            trigger: JSONValue, conditions: [JSONValue], action: JSONValue, behavior: Behavior, ui: JSONValue
        ) {
            self.id = id
            self.name = name
            self.enabled = enabled
            self.priority = priority
            self.profileId = profileId
            self.trigger = trigger
            self.conditions = conditions
            self.action = action
            self.behavior = behavior
            self.ui = ui
        }
    }

    /// An action compass as written in the file. Directions and actions
    /// are checked when the configuration is interpreted, so one bad slot
    /// is reported instead of making the whole file unreadable.
    public struct Compass: Codable, Equatable, Sendable {
        public struct Slot: Codable, Equatable, Sendable {
            public var direction: String
            public var name: String?
            public var action: JSONValue

            public init(direction: String, name: String? = nil, action: JSONValue) {
                self.direction = direction
                self.name = name
                self.action = action
            }
        }

        public struct AppPage: Codable, Equatable, Sendable {
            public var bundleId: String
            public var slots: [Slot]

            public init(bundleId: String, slots: [Slot]) {
                self.bundleId = bundleId
                self.slots = slots
            }
        }

        public var id: String
        public var name: String
        public var slots: [Slot]
        public var apps: [AppPage]?
        public var hintDelayMs: Int?
        public var deadZone: Double?
        public var returnPointer: Bool?

        public init(id: String, name: String, slots: [Slot], apps: [AppPage]? = nil,
                    hintDelayMs: Int? = nil, deadZone: Double? = nil, returnPointer: Bool? = nil) {
            self.id = id
            self.name = name
            self.slots = slots
            self.apps = apps
            self.hintDelayMs = hintDelayMs
            self.deadZone = deadZone
            self.returnPointer = returnPointer
        }
    }

    public var schemaVersion: Int
    public var configId: String
    public var engine: Engine
    public var activeProfileId: String
    public var profiles: [Profile]
    public var rules: [Rule]
    public var macros: [JSONValue]
    public var deviceSettings: [JSONValue]?
    public var compasses: [Compass]?
    /// Top-level fields this version does not know, kept as they are so a
    /// file written by a newer Clavimo loses nothing when saved here.
    public var otherFields: [String: JSONValue] = [:]

    public static let supportedSchemaVersion = 1

    public init(
        configId: String = UUID().uuidString.lowercased(),
        engine: Engine = Engine(enabledOnLaunch: false),
        activeProfileId: String = "default",
        profiles: [Profile] = [Profile(id: "default", name: "Default")],
        rules: [Rule] = [],
        macros: [JSONValue] = [],
        deviceSettings: [JSONValue]? = nil,
        compasses: [Compass]? = nil
    ) {
        schemaVersion = Self.supportedSchemaVersion
        self.configId = configId
        self.engine = engine
        self.activeProfileId = activeProfileId
        self.profiles = profiles
        self.rules = rules
        self.macros = macros
        self.deviceSettings = deviceSettings
        self.compasses = compasses
    }

    private struct FieldKey: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(_ string: String) { stringValue = string }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    private static let knownFields: Set<String> = [
        "schemaVersion", "configId", "engine", "activeProfileId", "profiles", "rules", "macros", "deviceSettings", "compasses",
    ]

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: FieldKey.self)
        schemaVersion = try container.decode(Int.self, forKey: FieldKey("schemaVersion"))
        configId = try container.decode(String.self, forKey: FieldKey("configId"))
        engine = try container.decode(Engine.self, forKey: FieldKey("engine"))
        activeProfileId = try container.decode(String.self, forKey: FieldKey("activeProfileId"))
        profiles = try container.decode([Profile].self, forKey: FieldKey("profiles"))
        rules = try container.decode([Rule].self, forKey: FieldKey("rules"))
        macros = try container.decode([JSONValue].self, forKey: FieldKey("macros"))
        deviceSettings = try container.decodeIfPresent([JSONValue].self, forKey: FieldKey("deviceSettings"))
        compasses = try container.decodeIfPresent([Compass].self, forKey: FieldKey("compasses"))
        for key in container.allKeys where !Self.knownFields.contains(key.stringValue) {
            otherFields[key.stringValue] = try container.decode(JSONValue.self, forKey: key)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: FieldKey.self)
        try container.encode(schemaVersion, forKey: FieldKey("schemaVersion"))
        try container.encode(configId, forKey: FieldKey("configId"))
        try container.encode(engine, forKey: FieldKey("engine"))
        try container.encode(activeProfileId, forKey: FieldKey("activeProfileId"))
        try container.encode(profiles, forKey: FieldKey("profiles"))
        try container.encode(rules, forKey: FieldKey("rules"))
        try container.encode(macros, forKey: FieldKey("macros"))
        try container.encodeIfPresent(deviceSettings, forKey: FieldKey("deviceSettings"))
        try container.encodeIfPresent(compasses, forKey: FieldKey("compasses"))
        for (key, value) in otherFields where !Self.knownFields.contains(key) {
            try container.encode(value, forKey: FieldKey(key))
        }
    }

    /// Stable, human-diffable JSON.
    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data = try encoder.encode(self)
        data.append(0x0A)
        return data
    }

    public static func decode(_ data: Data) throws -> ConfigDocument {
        let document = try JSONDecoder().decode(ConfigDocument.self, from: data)
        guard document.schemaVersion == supportedSchemaVersion else {
            throw ConfigLoadError.unsupportedSchemaVersion(document.schemaVersion)
        }
        return document
    }
}

public enum ConfigLoadError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case unknownActiveProfile(String)
    case unknownParentProfile(String)
    case profileCycle(String)
}

/// Why an enabled rule or device setting cannot run in the current engine.
/// The app turns these into localized sentences; `description` is the
/// English text used by the command line tools.
public enum UnsupportedReason: Equatable, Sendable, CustomStringConvertible {
    case invalidRule
    case invalidCondition(String)
    case unsupportedCondition(String)
    case unsupportedCombination(trigger: String, action: String)
    case bothSidesSwap
    case modifierKeyChord
    case chordOrder
    case invalidMouseButton
    case missingLeaderPolicy
    case chordBehavior
    case keyNamespace
    case sideSpecificChordModifiers
    case unsupportedAction(String)
    case trackpadSettings
    case pointerSettings
    case noScrollChange
    case perDeviceScrolling
    case displayScope
    case unsupportedScrollField(String)
    case unsupportedScrollMode(String)
    case scrollValueOutOfRange(mode: String)
    case invalidTrackpadTrigger
    case invalidKeyBehavior(String)
    /// A rule or slot opens a compass that does not exist.
    case unknownCompass(String)
    /// A compass slot with a direction that does not exist.
    case invalidCompassDirection(String)
    /// Two slots of one compass page share a direction.
    case duplicateCompassDirection(String)
    /// A compass without an id, or with two definitions of the same id.
    case invalidCompass

    public var description: String {
        switch self {
        case .invalidRule: "the rule is incomplete or malformed"
        case let .invalidCondition(kind): "the \(kind) condition is missing its value"
        case let .unsupportedCondition(kind): "condition \(kind) is not supported"
        case let .unsupportedCombination(trigger, action): "\(trigger) -> \(action) is not supported yet"
        case .bothSidesSwap: "sideMode both is not supported yet; add one rule per side"
        case .modifierKeyChord: "only modifier + mouse button chords are supported yet"
        case .chordOrder: "only leaderThenMouse order is supported"
        case .invalidMouseButton: "invalid mouse button"
        case .missingLeaderPolicy: "letter key chords need an explicit leaderPolicy"
        case .chordBehavior: "chords currently require consumeTrigger, fireOn down and repeat once"
        case .keyNamespace: "only macVirtualKeyCode keys are supported"
        case .sideSpecificChordModifiers: "side-specific chord modifiers are not supported yet"
        case let .unsupportedAction(kind): "action \(kind) is not supported yet"
        case .trackpadSettings: "only mouse and trackpad device settings are supported"
        case .pointerSettings: "mouse pointer settings support only accelerationMode disabled or system, for every mouse or one mouse (vendorId and productId)"
        case .noScrollChange: "no supported scroll change in this setting"
        case .perDeviceScrolling: "per-device scrolling is not supported yet"
        case .displayScope: "display scope is not supported"
        case let .unsupportedScrollField(field): "scroll \(field) is not supported yet"
        case let .unsupportedScrollMode(mode): "scroll mode \(mode) is not supported yet"
        case let .scrollValueOutOfRange(mode): "the \(mode) value is out of range"
        case .invalidTrackpadTrigger: "the trackpad gesture is incomplete or not supported"
        case let .invalidKeyBehavior(detail): "the keyboard rule is incomplete: \(detail)"
        case let .unknownCompass(id): "there is no compass with the id \(id)"
        case let .invalidCompassDirection(direction): "\(direction) is not a compass direction"
        case let .duplicateCompassDirection(direction): "two slots use the direction \(direction)"
        case .invalidCompass: "the compass needs a unique id"
        }
    }
}

/// Why an enabled rule is not active in the current engine.
public struct ConfigIssue: Equatable, Sendable, CustomStringConvertible {
    public let ruleID: String
    public let ruleName: String
    public let reason: UnsupportedReason

    public var description: String { "\(ruleName): \(reason)" }
}

public struct InterpretedConfig: Equatable, Sendable {
    public var definitions: [RuleDefinition]
    /// Enabled rules in the active profile that cannot run yet. They are
    /// reported, never applied partially.
    public var unsupported: [ConfigIssue]
    /// Action compasses by id. A slot that cannot run is left out and
    /// reported in `unsupported` with the compass's id and name.
    public var compasses: [String: CompassDefinition] = [:]
    /// Which mice move without pointer acceleration: every mouse unless
    /// the configuration says otherwise.
    public var pointerAcceleration = PointerAccelerationPolicy()
}

extension ConfigDocument {
    /// The active profile followed by the profiles it inherits from,
    /// nearest first.
    public func profileChain() throws -> [String] {
        var chain: [String] = []
        var current: String? = activeProfileId
        while let id = current {
            guard let profile = profiles.first(where: { $0.id == id }) else {
                throw id == activeProfileId ? ConfigLoadError.unknownActiveProfile(id) : ConfigLoadError.unknownParentProfile(id)
            }
            guard !chain.contains(id) else { throw ConfigLoadError.profileCycle(id) }
            chain.append(id)
            current = profile.inherits
        }
        return chain
    }

    /// Translates enabled rules and device settings of the active profile
    /// and the profiles it inherits from into engine rule definitions.
    /// A rule in a nearer profile replaces inherited rules with the same
    /// trigger. Anything the engine cannot run is reported as unsupported.
    public func interpret() throws -> InterpretedConfig {
        let chain = try profileChain()
        var result = InterpretedConfig(definitions: [], unsupported: [])
        let compassIDs = Set((compasses ?? []).map(\.id))
        var claimed: Set<String> = []
        var pointerClaimed: Set<DeviceID> = []
        var allMiceClaimed = false
        // Nearest profile first, so its rules claim triggers before
        // inherited rules are considered.
        for profileID in chain {
            var level: [RuleDefinition] = []
            for rule in rules where rule.enabled && rule.profileId == profileID {
                switch Self.translate(rule) {
                case let .success(definition):
                    if let missing = definition.openedCompasses.subtracting(compassIDs).sorted().first {
                        result.unsupported.append(ConfigIssue(ruleID: rule.id, ruleName: rule.name, reason: .unknownCompass(missing)))
                    } else {
                        level.append(definition)
                    }
                case let .failure(reason):
                    result.unsupported.append(ConfigIssue(ruleID: rule.id, ruleName: rule.name, reason: reason.reason))
                }
            }
            for setting in deviceSettings ?? [] {
                guard setting["enabled"] == .bool(true), setting["profileId"]?.string == profileID else { continue }
                let id = setting["id"]?.string ?? "?"
                let name = setting["name"]?.string ?? id
                // Pointer settings change the mice themselves, not events;
                // the nearest profile decides, for all mice and for each one.
                if setting["pointer"] != nil, setting["scrolling"] == nil {
                    switch Self.pointerSetting(setting) {
                    case let .success((device?, off)):
                        if !pointerClaimed.contains(device) {
                            pointerClaimed.insert(device)
                            result.pointerAcceleration.mice[device] = off
                        }
                    case let .success((nil, off)):
                        if !allMiceClaimed {
                            allMiceClaimed = true
                            result.pointerAcceleration.allMiceOff = off
                        }
                    case let .failure(error):
                        result.unsupported.append(ConfigIssue(ruleID: id, ruleName: name, reason: error.reason))
                    }
                    continue
                }
                do {
                    level.append(try Self.translateDeviceSetting(setting))
                } catch let error as Unsupported {
                    result.unsupported.append(ConfigIssue(ruleID: id, ruleName: name, reason: error.reason))
                } catch {
                    result.unsupported.append(ConfigIssue(ruleID: id, ruleName: name, reason: .invalidRule))
                }
            }
            var levelClaims: Set<String> = []
            for definition in level where definition.triggerSignatures.isDisjoint(with: claimed) {
                result.definitions.append(definition)
                levelClaims.formUnion(definition.triggerSignatures)
            }
            claimed.formUnion(levelClaims)
        }
        let (compiled, issues) = interpretCompasses()
        result.compasses = compiled
        result.unsupported += issues
        return result
    }

    /// Valid compasses by id, and what is wrong with the others.
    public func interpretCompasses() -> (compasses: [String: CompassDefinition], issues: [ConfigIssue]) {
        var result: [String: CompassDefinition] = [:]
        var issues: [ConfigIssue] = []
        let all = compasses ?? []
        let ids = Set(all.map(\.id))
        for compass in all {
            let name = compass.name.isEmpty ? compass.id : compass.name
            func report(_ reason: UnsupportedReason) {
                issues.append(ConfigIssue(ruleID: compass.id, ruleName: name, reason: reason))
            }
            guard !compass.id.isEmpty, all.filter({ $0.id == compass.id }).count == 1 else {
                report(.invalidCompass)
                continue
            }
            func page(_ slots: [Compass.Slot]) -> [CompassDirection: CompassSlot] {
                var page: [CompassDirection: CompassSlot] = [:]
                for slot in slots {
                    guard let direction = CompassDirection(rawValue: slot.direction) else {
                        report(.invalidCompassDirection(slot.direction))
                        continue
                    }
                    guard page[direction] == nil else {
                        report(.duplicateCompassDirection(slot.direction))
                        continue
                    }
                    do {
                        let action: CompassAction
                        if slot.action["kind"]?.string == "none" {
                            action = .none
                        } else {
                            let command = try Self.action(slot.action)
                            if case let .openCompass(target) = command, !ids.contains(target) {
                                report(.unknownCompass(target))
                                continue
                            }
                            action = .action(command)
                        }
                        page[direction] = CompassSlot(name: slot.name ?? "", action: action)
                    } catch let error as Unsupported {
                        report(error.reason)
                    } catch {
                        report(.invalidRule)
                    }
                }
                return page
            }
            var apps: [String: [CompassDirection: CompassSlot]] = [:]
            for app in compass.apps ?? [] where !app.bundleId.isEmpty {
                apps[app.bundleId] = page(app.slots)
            }
            result[compass.id] = CompassDefinition(
                id: compass.id, name: name, slots: page(compass.slots), apps: apps,
                hintDelayMilliseconds: min(max(compass.hintDelayMs ?? CompassDefinition.defaultHintDelay,
                                               CompassDefinition.hintDelayRange.lowerBound), CompassDefinition.hintDelayRange.upperBound),
                deadZone: min(max(compass.deadZone ?? CompassDefinition.defaultDeadZone,
                                  CompassDefinition.deadZoneRange.lowerBound), CompassDefinition.deadZoneRange.upperBound),
                returnPointer: compass.returnPointer ?? true
            )
        }
        return (result, issues)
    }

    /// Mouse wheel direction and scroll modes are supported. Pointer
    /// settings and smoothed scrolling are reported as unsupported.
    /// A mouse pointer setting: one mouse (vendorId and productId) or every
    /// mouse (neither), and whether acceleration is off. Only switching
    /// acceleration off or leaving it to macOS is supported.
    private static func pointerSetting(_ setting: JSONValue) -> Result<(DeviceID?, Bool), Unsupported> {
        let scope = setting["scope"]
        guard scope?["deviceClass"]?.string == "mouse", scope?["appBundleId"] == nil, scope?["displayId"] == nil else {
            return .failure(Unsupported(.pointerSettings))
        }
        let device: DeviceID?
        switch (scope?["vendorId"]?.string.flatMap(hexID), scope?["productId"]?.string.flatMap(hexID)) {
        case let (vendor?, product?): device = DeviceID(vendorID: vendor, productID: product)
        case (nil, nil) where scope?["vendorId"] == nil && scope?["productId"] == nil: device = nil
        default: return .failure(Unsupported(.pointerSettings))
        }
        let pointer = setting["pointer"]
        guard pointer?["speedMultiplier"] == nil, pointer?["acceleration"] == nil else { return .failure(Unsupported(.pointerSettings)) }
        switch pointer?["accelerationMode"]?.string ?? "system" {
        case "disabled": return .success((device, true))
        case "system": return .success((device, false))
        default: return .failure(Unsupported(.pointerSettings))
        }
    }

    private static func hexID(_ text: String) -> Int? {
        guard text.lowercased().hasPrefix("0x") else { return nil }
        return Int(text.dropFirst(2), radix: 16)
    }

    private static func translateDeviceSetting(_ setting: JSONValue) throws -> RuleDefinition {
        if setting["scope"]?["deviceClass"]?.string == "trackpad" {
            return try translateTrackpadSetting(setting)
        }
        guard setting["scope"]?["deviceClass"]?.string == "mouse" else {
            throw Unsupported(.trackpadSettings)
        }
        if let pointer = setting["pointer"], pointer["accelerationMode"]?.string != "system" || pointer["speedMultiplier"] != nil {
            throw Unsupported(.pointerSettings)
        }
        let vertical = try scrollAxis(setting["scrolling"]?["vertical"])
        let horizontal = try scrollAxis(setting["scrolling"]?["horizontal"])
        guard vertical.changesEvents || horizontal.changesEvents else {
            throw Unsupported(.noScrollChange)
        }
        var conditions = RuleConditions()
        let scope = setting["scope"]
        if scope?["vendorId"] != nil || scope?["productId"] != nil {
            // Scroll events cannot be attributed to a device yet; applying
            // the setting to every wheel would silently widen its scope.
            throw Unsupported(.perDeviceScrolling)
        }
        if let app = scope?["appBundleId"]?.string {
            conditions.onlyApps = [app]
        }
        if scope?["displayId"] != nil {
            throw Unsupported(.displayScope)
        }
        return .wheel(vertical: vertical, horizontal: horizontal, conditions: conditions)
    }

    /// Trackpad scrolling: direction per axis, one speed for both axes,
    /// and momentum. Pointer settings are not supported.
    private static func translateTrackpadSetting(_ setting: JSONValue) throws -> RuleDefinition {
        if setting["pointer"] != nil { throw Unsupported(.pointerSettings) }
        let scope = setting["scope"]
        if scope?["vendorId"] != nil || scope?["productId"] != nil { throw Unsupported(.perDeviceScrolling) }
        if scope?["displayId"] != nil { throw Unsupported(.displayScope) }
        var speeds: [Double] = []
        var reverse: [Bool] = []
        for axis in ["vertical", "horizontal"] {
            let config = setting["scrolling"]?[axis]
            reverse.append(config?["reverse"] == .bool(true))
            switch config?["mode"]?.string ?? "system" {
            case "system":
                break
            case "accelerated":
                guard let speed = config?["speedMultiplier"]?.number, TrackpadScrollSettings.speedRange.contains(speed) else {
                    throw Unsupported(.scrollValueOutOfRange(mode: "accelerated"))
                }
                speeds.append(speed)
            case let other:
                throw Unsupported(.unsupportedScrollMode(other))
            }
        }
        guard Set(speeds).count <= 1 else { throw Unsupported(.unsupportedScrollField("speedMultiplier")) }
        let settings = TrackpadScrollSettings(
            reverseVertical: reverse[0], reverseHorizontal: reverse[1], speed: speeds.first ?? 1,
            momentum: setting["scrolling"]?["momentum"] != .bool(false)
        )
        guard settings.changesEvents else { throw Unsupported(.noScrollChange) }
        var conditions = RuleConditions()
        if let app = scope?["appBundleId"]?.string { conditions.onlyApps = [app] }
        return .trackpadScroll(settings, conditions: conditions)
    }

    private static func scrollAxis(_ config: JSONValue?) throws -> ScrollAxisSettings {
        guard let config else { return .unchanged }
        for key in ["acceleration"] where config[key] != nil {
            throw Unsupported(.unsupportedScrollField(key))
        }
        if config["smoothing"] != nil, config["mode"]?.string != "smoothed" {
            throw Unsupported(.unsupportedScrollField("smoothing"))
        }
        let mode: ScrollMode
        switch config["mode"]?.string ?? "system" {
        case "system":
            mode = .system
        case "accelerated":
            guard let speed = config["speedMultiplier"]?.number, ScrollMode.speedRange.contains(speed) else {
                throw Unsupported(.scrollValueOutOfRange(mode: "accelerated"))
            }
            mode = .accelerated(speed: speed)
        case "byLines":
            guard let lines = config["distanceLines"]?.int, ScrollMode.linesRange.contains(lines) else {
                throw Unsupported(.scrollValueOutOfRange(mode: "byLines"))
            }
            mode = .byLines(lines)
        case "byPixels":
            guard let pixels = config["distancePixels"]?.number, ScrollMode.pixelsRange.contains(pixels) else {
                throw Unsupported(.scrollValueOutOfRange(mode: "byPixels"))
            }
            mode = .byPixels(pixels)
        case "smoothed":
            let pixels = config["distancePixels"]?.number ?? SmoothScroller.Settings.standard.pixelsPerNotch
            let duration = config["smoothing"]?["response"]?.number ?? SmoothScroller.Settings.standard.duration
            guard SmoothScroller.Settings.pixelsRange.contains(pixels), SmoothScroller.Settings.durationRange.contains(duration) else {
                throw Unsupported(.scrollValueOutOfRange(mode: "smoothed"))
            }
            mode = .smoothed(SmoothScroller.Settings(pixelsPerNotch: pixels, duration: duration))
        case let other:
            throw Unsupported(.unsupportedScrollMode(other))
        }
        return ScrollAxisSettings(reverse: config["reverse"] == .bool(true), mode: mode)
    }

    private struct Unsupported: Error {
        let reason: UnsupportedReason
        init(_ reason: UnsupportedReason) { self.reason = reason }
    }

    private static func translate(_ rule: Rule) -> Result<RuleDefinition, Unsupported> {
        do {
            return .success(try translateOrThrow(rule))
        } catch let error as Unsupported {
            return .failure(error)
        } catch {
            return .failure(Unsupported(.invalidRule))
        }
    }

    private static func conditions(_ values: [JSONValue]) throws -> RuleConditions {
        var result = RuleConditions()
        for value in values {
            switch value["kind"]?.string {
            case "appIs":
                guard let id = value["bundleId"]?.string, !id.isEmpty else { throw Unsupported(.invalidCondition("appIs")) }
                result.onlyApps.insert(id)
            case "appIsNot":
                guard let id = value["bundleId"]?.string, !id.isEmpty else { throw Unsupported(.invalidCondition("appIsNot")) }
                result.exceptApps.insert(id)
            case "physicalDeviceIs":
                guard let text = value["deviceId"]?.string, let device = DeviceID(string: text) else {
                    throw Unsupported(.invalidCondition("physicalDeviceIs"))
                }
                result.devices.insert(device)
            case "inputSourceIs":
                guard let id = value["inputSourceId"]?.string, !id.isEmpty else { throw Unsupported(.invalidCondition("inputSourceIs")) }
                result.inputSources.insert(id)
            case let kind:
                throw Unsupported(.unsupportedCondition(kind ?? "unknown"))
            }
        }
        return result
    }

    private static func translateOrThrow(_ rule: Rule) throws -> RuleDefinition {
        let conditions = try conditions(rule.conditions)
        guard let triggerKind = rule.trigger["kind"]?.string, let actionKind = rule.action["kind"]?.string else {
            throw Unsupported(.invalidRule)
        }
        let behavior = rule.behavior

        switch (triggerKind, actionKind) {
        case ("keyPair", "swapKeys"):
            let first = try key(rule.trigger["first"])
            let second = try key(rule.trigger["second"])
            let sideMode = rule.action["sideMode"]?.string ?? "asSpecified"
            guard sideMode != "both" else {
                throw Unsupported(.bothSidesSwap)
            }
            return .swap(first, second, conditions: conditions)

        case ("key", "sendKey"):
            let from = try key(rule.trigger["key"])
            let to = try key(rule.action["key"])
            return .remap(from: from, to: to, conditions: conditions)

        case ("key", _):
            guard rule.trigger["phase"] == nil || rule.trigger["phase"]?.string == "down" else {
                throw Unsupported(.invalidKeyBehavior("only key presses can trigger an output"))
            }
            return .keyOutput(id: rule.id, key: try key(rule.trigger["key"]), output: try keyOutput(rule.action), conditions: conditions)

        case ("tapHold", "tapHold"):
            guard let threshold = rule.trigger["thresholdMs"]?.int, let tapValue = rule.action["tap"],
                  let holdValue = rule.action["hold"] else {
                throw Unsupported(.invalidKeyBehavior("tap, hold and thresholdMs are required"))
            }
            let interrupt: TapHoldSettings.Interrupt
            switch rule.trigger["interruptPolicy"]?.string ?? "anyOtherKey" {
            case "anyOtherKey": interrupt = .holdOnOtherKey
            case "permissiveHold": interrupt = .permissive
            case "none": interrupt = .timeOnly
            case let other: throw Unsupported(.invalidKeyBehavior("unknown interruptPolicy \(other)"))
            }
            let settings = TapHoldSettings(
                holdAfterMilliseconds: threshold,
                interrupt: interrupt,
                oppositeHandsOnly: rule.trigger["oppositeHandsOnly"] == .bool(true),
                typingStreakMilliseconds: rule.trigger["typingStreakMs"]?.int ?? 0,
                doubleTapMilliseconds: rule.trigger["doubleTapMs"]?.int ?? 250
            )
            return .tapHold(
                id: rule.id, key: try key(rule.trigger["key"]),
                tap: try keyOutput(tapValue), hold: try keyOutput(holdValue),
                doubleTap: try rule.action["doubleTap"].map(keyOutput),
                settings: settings, conditions: conditions
            )

        case ("layerKey", _):
            guard let layer = rule.trigger["layerId"]?.string, !layer.isEmpty else {
                throw Unsupported(.invalidKeyBehavior("layerId is required"))
            }
            return .layerKey(id: rule.id, layer: layer, key: try key(rule.trigger["key"]), output: try keyOutput(rule.action),
                             conditions: conditions)

        case ("keyCombo", _):
            let keys = try (rule.trigger["keys"]?.array ?? []).map { try key($0) }
            guard ComboRule.keyCount.contains(keys.count), Set(keys).count == keys.count else {
                throw Unsupported(.invalidKeyBehavior("a combo needs two or three different keys"))
            }
            return .combo(id: rule.id, keys: Set(keys), output: try keyOutput(rule.action),
                          windowMilliseconds: rule.trigger["windowMs"]?.int ?? ComboRule.defaultWindowMilliseconds,
                          conditions: conditions)

        case ("modifierTap", _):
            let modifiers = try genericModifiers(rule.trigger["modifiers"])
            guard ModifierTapRule.modifierCount.contains(modifiers.rawValue.nonzeroBitCount), !modifiers.contains(.function) else {
                throw Unsupported(.invalidKeyBehavior("a modifier tap needs two to four modifiers, without Fn"))
            }
            return .modifierTap(id: rule.id, modifiers: modifiers, output: try keyOutput(rule.action), conditions: conditions)

        case ("keySequence", _):
            let keys = try (rule.trigger["keys"]?.array ?? []).map { try key($0) }
            guard SequenceRule.keyCount.contains(keys.count) else {
                throw Unsupported(.invalidKeyBehavior("a sequence needs one to four keys"))
            }
            return .sequence(id: rule.id, keys: keys, output: try keyOutput(rule.action), conditions: conditions)

        case ("mouseButton", _):
            guard let number = rule.trigger["mouseButton"]?.int, let button = MouseButton(userFacingNumber: number) else {
                throw Unsupported(.invalidMouseButton)
            }
            guard rule.trigger["phase"] == nil || rule.trigger["phase"]?.string == "down" else {
                throw Unsupported(.chordBehavior)
            }
            try requireFireOnceOnDown(behavior)
            return .mouseChord(
                id: rule.id,
                leader: .modifiers(try genericModifiers(rule.trigger["requiredModifiers"])),
                button: button,
                action: try action(rule.action),
                priority: rule.priority,
                allowProtectedButton: behavior.allowProtectedButton ?? false,
                conditions: conditions
            )

        case ("modifierChord", _):
            guard rule.trigger["key"] == nil, let number = rule.trigger["mouseButton"]?.int,
                  let button = MouseButton(userFacingNumber: number) else {
                throw Unsupported(.modifierKeyChord)
            }
            try requireFireOnceOnDown(behavior)
            let modifiers = try genericModifiers(rule.trigger["requiredModifiers"])
            return .mouseChord(
                id: rule.id,
                leader: .modifiers(modifiers),
                button: button,
                action: try action(rule.action),
                priority: rule.priority,
                allowProtectedButton: behavior.allowProtectedButton ?? false,
                conditions: conditions
            )

        case ("keyMouseChord", _):
            guard rule.trigger["order"]?.string == "leaderThenMouse" else {
                throw Unsupported(.chordOrder)
            }
            guard let number = rule.trigger["mouseButton"]?.int, let button = MouseButton(userFacingNumber: number) else {
                throw Unsupported(.invalidMouseButton)
            }
            try requireFireOnceOnDown(behavior)
            let leader = try key(rule.trigger["leaderKey"])
            let policy: LeaderPolicy
            switch behavior.leaderPolicy {
            case "boundedWindow":
                policy = .boundedWindow(milliseconds: behavior.leaderWindowMs ?? LeaderPolicy.defaultWindowMilliseconds)
            case "deferredUntilUp":
                policy = .deferredUntilUp
            case "nonConsuming":
                policy = .nonConsuming
            default:
                throw Unsupported(.missingLeaderPolicy)
            }
            return .mouseChord(
                id: rule.id,
                leader: .key(leader, policy),
                button: button,
                action: try action(rule.action),
                priority: rule.priority,
                allowProtectedButton: behavior.allowProtectedButton ?? false,
                conditions: conditions
            )

        case ("trackpadGesture", _), ("trackpadClick", _):
            guard conditions.devices.isEmpty else { throw Unsupported(.unsupportedCondition("physicalDeviceIs")) }
            var zone: TrackpadZone?
            if let name = rule.trigger["zone"]?.string {
                guard let parsed = TrackpadZone(rawValue: name) else { throw Unsupported(.invalidTrackpadTrigger) }
                zone = parsed
            }
            return .trackpad(
                id: rule.id,
                trigger: try trackpadTrigger(rule.trigger),
                modifiers: try genericModifiers(rule.trigger["requiredModifiers"]),
                action: try action(rule.action),
                priority: rule.priority,
                conditions: conditions,
                zone: zone
            )

        default:
            throw Unsupported(.unsupportedCombination(trigger: triggerKind, action: actionKind))
        }
    }

    private static func trackpadTrigger(_ trigger: JSONValue) throws -> TrackpadTrigger {
        let fingers = trigger["fingers"]?.int
        if trigger["kind"]?.string == "trackpadClick" {
            if let corner = trigger["corner"]?.string {
                guard fingers == nil, let corner = TrackpadCorner(rawValue: corner) else { throw Unsupported(.invalidTrackpadTrigger) }
                return .cornerClick(corner)
            }
            guard let fingers else { throw Unsupported(.invalidTrackpadTrigger) }
            return .click(fingers: fingers)
        }
        switch trigger["gesture"]?.string {
        case "tap":
            guard let fingers else { throw Unsupported(.invalidTrackpadTrigger) }
            return .gesture(.tap(fingers: fingers))
        case "tipTap":
            guard let side = trigger["side"]?.string.flatMap(GestureEvent.Side.init(rawValue:)) else {
                throw Unsupported(.invalidTrackpadTrigger)
            }
            return .gesture(.tipTap(side))
        case "swipe":
            guard let fingers, let direction = trigger["direction"]?.string.flatMap(GestureEvent.Direction.init(rawValue:)) else {
                throw Unsupported(.invalidTrackpadTrigger)
            }
            return .gesture(.swipe(fingers: fingers, direction))
        case "rotate":
            guard fingers == nil || fingers == 2,
                  let rotation = trigger["direction"]?.string.flatMap(GestureEvent.Rotation.init(rawValue:)) else {
                throw Unsupported(.invalidTrackpadTrigger)
            }
            return .gesture(.rotate(rotation))
        default:
            throw Unsupported(.invalidTrackpadTrigger)
        }
    }

    /// What a keyboard rule produces. Anything that is not a key, modifier,
    /// layer or sequence output is an action.
    private static func keyOutput(_ value: JSONValue) throws -> KeyOutput {
        switch value["kind"]?.string {
        case "sendKey":
            return .key(try key(value["key"]), [])
        case "sendShortcut":
            return .key(try key(value["key"]), try genericModifiers(value["modifiers"]))
        case "holdModifiers":
            return .modifiers(try sideModifiers(value["modifiers"]))
        case "oneShotModifiers":
            return .oneShot(try sideModifiers(value["modifiers"]))
        case "holdLayer":
            guard let layer = value["layerId"]?.string, !layer.isEmpty else { throw Unsupported(.invalidKeyBehavior("layerId is required")) }
            return .layer(layer)
        case "toggleLayer":
            guard let layer = value["layerId"]?.string, !layer.isEmpty else { throw Unsupported(.invalidKeyBehavior("layerId is required")) }
            return .toggleLayer(layer)
        case "startSequence":
            return .startSequence
        case "none", "disableInput":
            return .none
        default:
            return .action(try action(value))
        }
    }

    /// Side-specific modifiers for output; generic names mean the left key.
    private static func sideModifiers(_ value: JSONValue?) throws -> ModifierSet {
        var result: ModifierSet = []
        for item in value?.array ?? [] {
            switch item.string {
            case "command", "leftCommand": result.insert(.leftCommand)
            case "option", "leftOption": result.insert(.leftOption)
            case "control", "leftControl": result.insert(.leftControl)
            case "shift", "leftShift": result.insert(.leftShift)
            case "rightCommand": result.insert(.rightCommand)
            case "rightOption": result.insert(.rightOption)
            case "rightControl": result.insert(.rightControl)
            case "rightShift": result.insert(.rightShift)
            default: throw Unsupported(.invalidKeyBehavior("unknown modifier"))
            }
        }
        guard !result.isEmpty else { throw Unsupported(.invalidKeyBehavior("no modifiers")) }
        return result
    }

    private static func requireFireOnceOnDown(_ behavior: Behavior) throws {
        guard behavior.consumeTrigger, behavior.fireOn == "down", behavior.repeat == "once" else {
            throw Unsupported(.chordBehavior)
        }
    }

    private static func key(_ value: JSONValue?) throws -> KeyCode {
        guard let value, value["codeNamespace"]?.string == "macVirtualKeyCode",
              let code = value["code"]?.int, (0...Int(UInt16.max)).contains(code) else {
            throw Unsupported(.keyNamespace)
        }
        return KeyCode(UInt16(code))
    }

    private static func genericModifiers(_ value: JSONValue?) throws -> GenericModifiers {
        var result: GenericModifiers = []
        for item in value?.array ?? [] {
            switch item.string {
            case "command": result.insert(.command)
            case "option": result.insert(.option)
            case "control": result.insert(.control)
            case "shift": result.insert(.shift)
            case "function": result.insert(.function)
            default:
                throw Unsupported(.sideSpecificChordModifiers)
            }
        }
        return result
    }

    private static func action(_ value: JSONValue) throws -> ActionCommand {
        switch value["kind"]?.string {
        case "nextWorkspace": return .nextWorkspace
        case "previousWorkspace": return .previousWorkspace
        case "missionControl": return .missionControl
        case "applicationWindows": return .applicationWindows
        case "sendShortcut":
            return .shortcut(try key(value["key"]), try genericModifiers(value["modifiers"]))
        case "mouseClick":
            guard let number = value["mouseButton"]?.int, let button = MouseButton(userFacingNumber: number) else {
                throw Unsupported(.invalidMouseButton)
            }
            return .click(button)
        case "launchApp":
            guard let bundleID = value["bundleId"]?.string, !bundleID.isEmpty else { throw Unsupported(.unsupportedAction("launchApp")) }
            return .launchApp(bundleID)
        case "mediaKey":
            guard let key = value["key"]?.string.flatMap(MediaKey.init(rawValue:)) else { throw Unsupported(.unsupportedAction("mediaKey")) }
            return .media(key)
        case "toggleCapsLock":
            return .toggleCapsLock
        case "openCompass":
            guard let id = value["compassId"]?.string, !id.isEmpty else { throw Unsupported(.unsupportedAction("openCompass")) }
            return .openCompass(id)
        case "menuItem":
            let path = (value["path"]?.array ?? []).compactMap(\.string)
            guard !path.isEmpty, !path.contains(where: \.isEmpty) else { throw Unsupported(.unsupportedAction("menuItem")) }
            return .menuItem(path)
        case let kind:
            throw Unsupported(.unsupportedAction(kind ?? "unknown"))
        }
    }
}
