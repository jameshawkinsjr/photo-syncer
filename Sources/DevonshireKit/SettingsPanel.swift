#if canImport(AppKit)
import SwiftUI

/// One tab of the Settings panel. Its content's views are stacked `settingsRowSpacing` apart.
public struct SettingsTab: Identifiable {
    public let id: String
    public let title: String
    let content: () -> AnyView

    public init<Content: View>(id: String, title: String, @ViewBuilder content: @escaping () -> Content) {
        self.id = id
        self.title = title
        self.content = { AnyView(VStack(alignment: .leading, spacing: KitMetric.settingsRowSpacing) { content() }) }
    }
}

/// Title, tab strip, and the selected tab's content in a scroll view on `KitColor.page`.
/// A `selection` that names no tab shows the first.
public struct SettingsPanel: View {
    private let tabs: [SettingsTab]
    @Binding private var selection: String

    public init(tabs: [SettingsTab], selection: Binding<String>) {
        self.tabs = tabs
        _selection = selection
    }

    public var body: some View {
        let current = tabs.first { $0.id == selection } ?? tabs.first
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(KitCopyText.labelSettings)
                    .kitFont(KitMetric.settingsTitleSize, weight: .bold)
                    .padding(.bottom, KitMetric.settingsTitleSpacing)
                ZStack(alignment: .bottom) {
                    Rectangle().fill(KitColor.border).frame(height: 1)
                    HStack(spacing: KitMetric.settingsTabSpacing) {
                        ForEach(tabs) { tab in
                            TabButton(title: tab.title, selected: tab.id == current?.id) { selection = tab.id }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.bottom, KitMetric.settingsTabStripSpacing)
                current?.content()
            }
            .foregroundStyle(KitColor.text)
            .padding(EdgeInsets(top: KitMetric.settingsPaddingTop, leading: KitMetric.settingsPaddingX,
                                bottom: KitMetric.settingsPaddingBottom, trailing: KitMetric.settingsPaddingX))
            .frame(maxWidth: KitMetric.settingsMaxWidth)
            .frame(maxWidth: .infinity)
        }
        .background(KitColor.page)
    }
}

private struct TabButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text(title)
                    .kitFont(KitMetric.typeSize, weight: selected ? .medium : .regular)
                    .foregroundStyle(selected ? KitColor.text : KitColor.muted)
                    .padding(.vertical, KitMetric.settingsTabPaddingY)
                    .padding(.horizontal, KitMetric.settingsTabPaddingX)
                // The underline covers the strip's hairline, as the web tab's border does.
                Rectangle()
                    .fill(selected ? KitColor.accent : Color.clear)
                    .frame(height: KitMetric.settingsTabUnderline)
            }
            .fixedSize()
            .contentShape(Rectangle())
        }
        .buttonStyle(BareButtonStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A Settings row: the label and its help on the left, the control on the right, top-aligned.
public struct SettingsRow<Control: View>: View {
    private let label: String
    private let help: String?
    private let control: Control
    @State private var hasSwitch = false

    public init(_ label: String, help: String? = nil, @ViewBuilder control: () -> Control) {
        self.label = label
        self.help = help
        self.control = control()
    }

    public var body: some View {
        HStack(alignment: .top, spacing: KitMetric.settingsControlSpacing) {
            VStack(alignment: .leading, spacing: KitMetric.settingsHelpSpacing) {
                Text(label)
                    .kitFont(KitMetric.settingsLabelSize, weight: .medium)
                    .foregroundStyle(KitColor.text)
                if let help {
                    Text(help)
                        .kitFont(KitMetric.settingsHelpSize)
                        .foregroundStyle(KitColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(hasSwitch)
            HStack(spacing: KitMetric.settingsControlGap) { control }
                .environment(\.settingsRow, SettingsRowText(label: label, help: help))
        }
        .onPreferenceChange(SettingsRowHasSwitch.self) { hasSwitch = $0 }
    }
}
#endif
