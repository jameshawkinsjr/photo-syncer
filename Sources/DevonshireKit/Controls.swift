#if canImport(AppKit)
import AppKit
import SwiftUI

/// The kit's switch: 32 × 18, `accent` when on and `borderStrong` when off, a white knob.
/// The label isn't drawn. In a `SettingsRow`, VoiceOver names the switch after the row and reads the row's help
/// as its hint, so `Toggle("", isOn:)` is enough there; elsewhere the Toggle's own label names it.
public struct KitToggleStyle: ToggleStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        KitSwitch(configuration: configuration)
    }
}

private struct KitSwitch: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.settingsRow) private var row

    var body: some View {
        let on = configuration.isOn
        Button { configuration.isOn.toggle() } label: {
            Capsule()
                .fill(on ? KitColor.accent : KitColor.borderStrong)
                .frame(width: KitMetric.settingsSwitchWidth, height: KitMetric.settingsSwitchHeight)
                .overlay(alignment: on ? .trailing : .leading) {
                    // White and the shadow are kit.css's `.dl-toggle::after`; the palette has no token for them.
                    Circle()
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.25), radius: 1, x: 0, y: 1)
                        .frame(width: KitMetric.settingsKnobSize, height: KitMetric.settingsKnobSize)
                        .padding(KitMetric.settingsKnobInset)
                }
                .animation(.easeOut(duration: 0.15), value: on)
                .opacity(isEnabled ? 1 : 0.5)
        }
        .buttonStyle(BareButtonStyle())
        .accessibilityRepresentation {
            if let row {
                // A shown label is read as a second element, and a hidden one turns the switch into a plain toggle
                // (AXToggle); a blank one named by accessibilityLabel stays a switch (AXSwitch), named once.
                Toggle("", isOn: configuration.$isOn).toggleStyle(.switch)
                    .accessibilityLabel(Text(row.label)).accessibilityHint(Text(row.help ?? ""))
            } else {
                // The label is a view here, so it can't go in accessibilityLabel (macOS 14); hidden, it still names it.
                Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch).labelsHidden()
            }
        }
        .preference(key: SettingsRowHasSwitch.self, value: true)
    }
}

/// The `SettingsRow` a control sits in, for a switch to take its label and help.
struct SettingsRowText {
    let label: String
    let help: String?
}

private struct SettingsRowKey: EnvironmentKey {
    static let defaultValue: SettingsRowText? = nil
}

extension EnvironmentValues {
    var settingsRow: SettingsRowText? {
        get { self[SettingsRowKey.self] }
        set { self[SettingsRowKey.self] = newValue }
    }
}

/// Whether a row holds a kit switch, which then reads the row's text, so the row doesn't read it as well.
struct SettingsRowHasSwitch: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

/// The kit's small button: at least 24 high, 12pt text, `surface` with a `border` edge, `hover` under the pointer.
public struct KitSmallButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        SmallButton(configuration: configuration)
    }
}

private struct SmallButton: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: KitMetric.settingsButtonRadius)
        configuration.label
            // Its own width, however little the row leaves it (beside a text field, say).
            .fixedSize()
            .kitFont(KitMetric.settingsButtonTextSize)
            .foregroundStyle(KitColor.text)
            // + 1: the edge is drawn inside the frame, as the web's border-box border is.
            .padding(.vertical, KitMetric.settingsButtonPaddingY + 1)
            .padding(.horizontal, KitMetric.settingsButtonPaddingX + 1)
            .frame(minHeight: KitMetric.settingsButtonHeight)
            .background(hovered && isEnabled ? KitColor.hover : KitColor.surface, in: shape)
            .overlay(shape.strokeBorder(KitColor.border))
            .contentShape(shape)
            .opacity(isEnabled ? 1 : 0.5)
            .onHover { hovered = $0 }
    }
}

/// A button that draws only its label: the kit's rows, tabs and toggles draw their own states.
struct BareButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

extension View {
    /// The system font at `size`, in a line box `typeLineHeight` times the size, as the web's line-height gives.
    func kitFont(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        let font = NSFont.systemFont(ofSize: size)
        // SwiftUI's own line height, measured at 1x and 2x: the ascender rounded plus the descender rounded up (16 for 13pt).
        let line = font.ascender.rounded() + (-font.descender).rounded(.up) + font.leading
        let gap = max(0, size * KitMetric.typeLineHeight - line)
        return self
            .font(.system(size: size, weight: weight))
            .lineSpacing(gap)
            .padding(.vertical, gap / 2)
    }
}
#endif
