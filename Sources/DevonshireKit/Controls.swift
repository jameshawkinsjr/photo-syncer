#if canImport(AppKit)
import AppKit
import SwiftUI

/// The kit's switch: 32 × 18, `accent` when on and `borderStrong` when off, a white knob.
/// The label isn't drawn (the `SettingsRow` beside it names the switch); VoiceOver reads it as the switch's name.
public struct KitToggleStyle: ToggleStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        KitSwitch(configuration: configuration)
    }
}

private struct KitSwitch: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled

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
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.switch) }
    }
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
