import ClavimoCore
import ClavimoQuartz
import SwiftUI

struct MousePane: View {
    @Bindable var editor: ConfigEditor
    @State private var draft = MousePane.defaultDraft
    @State private var savedDraft: RuleDraft?
    @State private var ruleID: String?
    @State private var errorMessage: String?
    @State private var accelerationEnabled = SystemChecks.pointerAccelerationEnabled
    @State private var connectedMice: [MouseRow] = []
    @State private var accelerationError: String?

    static var defaultDraft: RuleDraft {
        var draft = RuleDraft()
        draft.kind = .wheel
        draft.enabled = false
        draft.vertical = RuleDraft.Axis()
        return draft
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Card {
                    VStack(alignment: .leading, spacing: Spacing.m) {
                        HStack {
                            SectionHeader(title: String(localized: "Mouse wheel"),
                                          subtitle: String(localized: "Applies to every mouse wheel. Trackpad and Magic Mouse scrolling are set in Trackpad."))
                            Spacer()
                            Toggle(String(localized: "Custom scrolling"), isOn: $draft.enabled)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                .accessibilityLabel(String(localized: "Custom scrolling"))
                        }
                        if draft.enabled {
                            Divider()
                            Grid(alignment: .leading, horizontalSpacing: Spacing.xl, verticalSpacing: Spacing.m) {
                                GridRow {
                                    Text(String(localized: "Vertical")).font(.headline)
                                    Text(String(localized: "Horizontal")).font(.headline)
                                }
                                GridRow(alignment: .top) {
                                    AxisControls(axis: $draft.vertical)
                                    AxisControls(axis: $draft.horizontal)
                                }
                            }
                        }
                        HStack {
                            if let errorMessage {
                                Label(errorMessage, systemImage: "exclamationmark.triangle").foregroundStyle(.red).font(.callout)
                            }
                            Spacer()
                            Button(String(localized: "Revert")) { load() }.disabled(!hasChanges)
                            Button(String(localized: "Apply")) { apply() }
                                .buttonStyle(.borderedProminent)
                                .disabled(!hasChanges)
                                .keyboardShortcut(.defaultAction)
                        }
                    }
                }

                Card {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        SectionHeader(title: String(localized: "Try it"), subtitle: String(localized: "Scroll here after applying to feel the result."))
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 6) {
                                ForEach(1...200, id: \.self) { line in
                                    Text(String(localized: "Line \(line)")).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                                }
                            }
                            .padding(Spacing.s)
                        }
                        .frame(height: 160)
                        .background(.background, in: RoundedRectangle(cornerRadius: 8))
                    }
                }

                accelerationCard
            }
            .padding(Spacing.xl)
        }
        .navigationTitle(String(localized: "Mouse & Scrolling"))
        .onAppear {
            load()
            refreshMice()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            accelerationEnabled = SystemChecks.pointerAccelerationEnabled
            refreshMice()
        }
    }

    // MARK: - Acceleration per mouse

    struct MouseRow: Identifiable, Equatable {
        let device: DeviceID
        let name: String
        let connected: Bool
        var id: DeviceID { device }
    }

    private var accelerationCard: some View {
        let policy = editor.pointerAcceleration
        return Card {
            VStack(alignment: .leading, spacing: Spacing.m) {
                HStack(alignment: .top) {
                    SectionHeader(title: String(localized: "Mice without acceleration"),
                                  subtitle: String(localized: "The pointer moves exactly as far as your hand, however fast you move it. Only mice change: the trackpad keeps the acceleration set in macOS."))
                    Spacer()
                    Toggle(String(localized: "Mice without acceleration"), isOn: Binding(
                        get: { policy.allMiceOff },
                        set: { accelerationError = editor.setAllMiceAcceleration(off: $0) }
                    ))
                    .toggleStyle(.switch)
                    .labelsHidden()
                }
                if !accelerationEnabled {
                    HStack(alignment: .top, spacing: Spacing.s) {
                        Image(systemName: "info.circle").foregroundStyle(Brand.violet).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text(String(localized: "macOS has acceleration off for every device, the trackpad included. To keep it on the trackpad, turn it back on in Mouse > Advanced; Clavimo then turns it off for mice only."))
                                .font(.callout).fixedSize(horizontal: false, vertical: true)
                            Button(String(localized: "Open Mouse Settings")) { SystemSettingsLink.open(.mouse) }
                        }
                    }
                }
                Divider()
                if connectedMice.isEmpty {
                    Text(String(localized: "No mouse is connected now. A mouse you connect follows the switch above."))
                        .font(.callout).foregroundStyle(.secondary)
                } else {
                    ForEach(connectedMice) { mouse in
                        HStack(spacing: Spacing.m) {
                            Image(systemName: "computermouse").foregroundStyle(.secondary).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: mouse.name)
                                if !mouse.connected {
                                    Text(String(localized: "Not connected")).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Toggle(String(localized: "No acceleration"), isOn: Binding(
                                get: { policy.isOff(mouse.device) },
                                set: { off in
                                    accelerationError = editor.setPointerAcceleration(off: off, for: mouse.device, name: mouse.name)
                                }
                            ))
                            .toggleStyle(.switch)
                        }
                    }
                }
                Text(String(localized: "The speed slider in macOS may stop changing a mouse without acceleration; set its speed with the mouse's sensitivity (DPI), for example in Logi Options+. Switching the setting or Clavimo off gives the mouse back to macOS."))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if let accelerationError {
                    Label(accelerationError, systemImage: "exclamationmark.triangle").foregroundStyle(.red).font(.callout)
                }
            }
        }
    }

    /// Connected mice, then mice with a setting of their own that are not
    /// connected now.
    private func refreshMice() {
        var rows = PointerAcceleration.status().map { MouseRow(device: $0.device, name: $0.name, connected: true) }
        for setting in editor.document?.deviceSettings ?? [] {
            guard case let .some(device?) = PointerSettings.target(setting), !rows.contains(where: { $0.device == device }) else { continue }
            let name = setting["name"]?.string.flatMap { $0.split(separator: ":").first.map(String.init) }
            rows.append(MouseRow(device: device, name: name ?? device.description, connected: false))
        }
        connectedMice = rows
    }

    private var hasChanges: Bool {
        if let savedDraft { return savedDraft != draft }
        return draft.enabled
    }

    private func load() {
        if let row = editor.rows.first(where: { $0.draft?.kind == .wheel }), let existing = row.draft {
            ruleID = row.id
            draft = existing
            savedDraft = existing
        } else {
            ruleID = nil
            draft = Self.defaultDraft
            savedDraft = nil
        }
        errorMessage = nil
    }

    private func apply() {
        var toSave = draft
        toSave.name = ""
        if !toSave.vertical.changesEvents && !toSave.horizontal.changesEvents {
            toSave.enabled = false
        }
        if !toSave.enabled, ruleID == nil {
            savedDraft = draft
            return
        }
        if !toSave.vertical.changesEvents && !toSave.horizontal.changesEvents, let ruleID {
            errorMessage = editor.delete(id: ruleID)
        } else {
            errorMessage = editor.upsert(toSave, id: ruleID)
        }
        if errorMessage == nil { load() }
    }
}

private struct AxisControls: View {
    @Binding var axis: RuleDraft.Axis

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Toggle(String(localized: "Reverse direction"), isOn: $axis.reverse)
            Picker(String(localized: "Distance"), selection: $axis.mode) {
                ForEach(RuleDraft.Axis.Mode.allCases) { Text($0.localizedTitle).tag($0) }
            }
            .frame(maxWidth: 240)
            switch axis.mode {
            case .system:
                EmptyView()
            case .accelerated:
                HStack {
                    Slider(value: $axis.speed, in: 0.1...5, step: 0.1) { Text(String(localized: "Speed")) }
                    Text("\(axis.speed.formatted(.number.precision(.fractionLength(1))))×").monospacedDigit().frame(width: 40)
                }
                .frame(maxWidth: 260)
            case .byLines:
                Stepper(String(localized: "\(axis.lines) lines per notch"), value: $axis.lines, in: 1...30)
            case .byPixels:
                HStack {
                    Slider(value: $axis.pixels, in: 10...300, step: 5) { Text(String(localized: "Pixels")) }
                    Text("\(Int(axis.pixels)) px").monospacedDigit().frame(width: 52)
                }
                .frame(maxWidth: 260)
            case .smoothed:
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack {
                        Slider(value: $axis.pixels, in: 10...300, step: 5) { Text(String(localized: "Distance")) }
                        Text("\(Int(axis.pixels)) px").monospacedDigit().frame(width: 52)
                    }
                    HStack {
                        Slider(value: $axis.duration, in: 0.05...1.0, step: 0.05) { Text(String(localized: "Glide")) }
                        Text("\(Int(axis.duration * 1000)) ms").monospacedDigit().frame(width: 52)
                    }
                }
                .frame(maxWidth: 280)
            }
            Text(axis.mode.localizedExplanation).font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: 260, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension RuleDraft.Axis.Mode {
    var localizedTitle: String {
        switch self {
        case .system: String(localized: "System")
        case .accelerated: String(localized: "Accelerated")
        case .byLines: String(localized: "By lines")
        case .byPixels: String(localized: "By pixels")
        case .smoothed: String(localized: "Smooth")
        }
    }

    var localizedExplanation: String {
        switch self {
        case .system: String(localized: "Distance and acceleration as set in macOS.")
        case .accelerated: String(localized: "The macOS acceleration curve, faster or slower.")
        case .byLines: String(localized: "The same number of lines for every notch, without acceleration.")
        case .byPixels: String(localized: "The same distance for every notch, without acceleration. Experimental.")
        case .smoothed: String(localized: "Each notch glides a fixed distance over a short animation, like a trackpad. Moving the trackpad or pausing stops it.")
        }
    }
}
