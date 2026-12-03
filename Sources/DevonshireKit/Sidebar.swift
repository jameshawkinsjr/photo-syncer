#if canImport(AppKit)
import SwiftUI

public struct SidebarItem<ID: Hashable>: Identifiable {
    public let id: ID
    public let title: String
    public let glyph: Glyph
    public let badge: String?
    /// A sub-row, indented under the row above it.
    public let indented: Bool

    public init(id: ID, title: String, glyph: Glyph, badge: String? = nil, indented: Bool = false) {
        self.id = id
        self.title = title
        self.glyph = glyph
        self.badge = badge
        self.indented = indented
    }
}

public struct SidebarSection<ID: Hashable> {
    public let title: String?
    public let items: [SidebarItem<ID>]

    public init(title: String? = nil, items: [SidebarItem<ID>]) {
        self.title = title
        self.items = items
    }
}

/// The whole sidebar column: the top strip with the collapse button, scrolling sections, then the pinned Settings row.
/// Choosing an item sets `selection` and clears `showsSettings`; the Settings row sets `showsSettings`.
public struct KitSidebar<ID: Hashable>: View {
    private let sections: [SidebarSection<ID>]
    @Binding private var selection: ID
    @Binding private var showsSettings: Bool
    @Binding private var collapsed: Bool
    private let topInset: CGFloat
    private let toggleTop: CGFloat

    /// `topInset` clears the window's traffic lights; it is each app's own. `toggleTop` puts the collapse
    /// button level with them: the default suits a hidden title bar's (centre 14).
    public init(sections: [SidebarSection<ID>], selection: Binding<ID>, showsSettings: Binding<Bool>,
                collapsed: Binding<Bool>, topInset: CGFloat = KitMetric.sidebarTopInset, toggleTop: CGFloat = KitMetric.toggleNativeTop) {
        self.sections = sections
        _selection = selection
        _showsSettings = showsSettings
        _collapsed = collapsed
        self.topInset = topInset
        self.toggleTop = toggleTop
    }

    public var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: KitMetric.sidebarRowSpacing) {
                        ForEach(sections.indices, id: \.self) { index in
                            if let title = sections[index].title {
                                Text(title)
                                    .kitFont(KitMetric.sidebarHeadingSize, weight: .medium)
                                    .foregroundStyle(KitColor.muted)
                                    .padding(EdgeInsets(top: KitMetric.sidebarHeadingPaddingTop, leading: KitMetric.sidebarRowPaddingX,
                                                        bottom: KitMetric.sidebarHeadingPaddingBottom, trailing: KitMetric.sidebarRowPaddingX))
                                    .accessibilityAddTraits(.isHeader)
                            }
                            ForEach(sections[index].items) { item in
                                SidebarRow(glyph: item.glyph, title: item.title, badge: item.badge, indented: item.indented,
                                           selected: !showsSettings && selection == item.id) {
                                    selection = item.id
                                    showsSettings = false
                                }
                            }
                        }
                    }
                }
                Rectangle()
                    .fill(KitColor.border)
                    .frame(height: 1)
                    .padding(.top, KitMetric.sidebarFootSpacing)
                SidebarRow(glyph: .settings, title: KitCopyText.labelSettings, selected: showsSettings) { showsSettings = true }
                    .padding(.top, KitMetric.sidebarFootSpacing)
            }
            .padding(EdgeInsets(top: topInset, leading: KitMetric.sidebarPaddingX,
                                bottom: KitMetric.sidebarPaddingBottom, trailing: KitMetric.sidebarPaddingX))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topTrailing) {
                SidebarToggle(collapsed: $collapsed)
                    .padding(.top, toggleTop)
                    .padding(.trailing, KitMetric.sidebarPaddingX)
            }
            .background(KitColor.sidebar)
            Rectangle().fill(KitColor.border).frame(width: 1)
        }
        .frame(width: KitMetric.sidebarWidth)
    }
}

private struct SidebarRow: View {
    let glyph: Glyph
    let title: String
    var badge: String? = nil
    var indented = false
    let selected: Bool
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: KitMetric.sidebarRowGap) {
                GlyphView(glyph, size: KitMetric.glyphSidebarSize)
                    .foregroundStyle(KitColor.muted)
                Text(title)
                    .kitFont(KitMetric.typeSize, weight: selected ? .medium : .regular)
                    .foregroundStyle(selected ? KitColor.text : KitColor.text2)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let badge {
                    Text(badge)
                        .kitFont(KitMetric.sidebarHeadingSize)
                        .foregroundStyle(KitColor.faint)
                }
            }
            .padding(EdgeInsets(top: KitMetric.sidebarRowPaddingY, leading: indented ? KitMetric.sidebarSubIndent : KitMetric.sidebarRowPaddingX,
                                bottom: KitMetric.sidebarRowPaddingY, trailing: KitMetric.sidebarRowPaddingX))
            .frame(minHeight: KitMetric.sidebarRowHeight)
            .background(selected ? KitColor.selected : hovered ? KitColor.hover : Color.clear,
                        in: RoundedRectangle(cornerRadius: KitMetric.sidebarRowRadius))
            .contentShape(Rectangle())
        }
        .buttonStyle(BareButtonStyle())
        .onHover { hovered = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// The collapse button on its own (glyph `panel-left`; help text "Hide sidebar" / "Show sidebar").
public struct SidebarToggle: View {
    @Binding private var collapsed: Bool
    @State private var hovered = false

    public init(collapsed: Binding<Bool>) {
        _collapsed = collapsed
    }

    public var body: some View {
        let tip = collapsed ? KitCopyText.labelShowSidebar : KitCopyText.labelHideSidebar
        Button { collapsed.toggle() } label: {
            GlyphView(.panelLeft, size: KitMetric.glyphSize)
                .foregroundStyle(KitColor.muted)
                .frame(width: KitMetric.toggleSize, height: KitMetric.toggleSize)
                .background(hovered ? KitColor.hover : Color.clear, in: RoundedRectangle(cornerRadius: KitMetric.toggleRadius))
                .contentShape(Rectangle())
        }
        .buttonStyle(BareButtonStyle())
        .onHover { hovered = $0 }
        .help(tip)
        .accessibilityLabel(tip)
    }
}

/// Sidebar beside detail, edge to edge. Collapsed: the sidebar is gone, the detail takes the full width,
/// and a `SidebarToggle` sits at the detail's top-left, `KitMetric.toggleLeft` in, clear of the traffic lights.
public struct KitSplitView<Sidebar: View, Detail: View>: View {
    @Binding private var collapsed: Bool
    private let toggleTop: CGFloat
    private let sidebar: Sidebar
    private let detail: Detail

    /// `toggleTop` places the floating button; give the `KitSidebar` the same value so the two line up.
    public init(collapsed: Binding<Bool>, toggleTop: CGFloat = KitMetric.toggleNativeTop,
                @ViewBuilder sidebar: () -> Sidebar, @ViewBuilder detail: () -> Detail) {
        _collapsed = collapsed
        self.toggleTop = toggleTop
        self.sidebar = sidebar()
        self.detail = detail()
    }

    static func showsSidebar(collapsed: Bool) -> Bool { !collapsed }

    public var body: some View {
        HStack(spacing: 0) {
            if Self.showsSidebar(collapsed: collapsed) { sidebar }
            detail.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .topLeading) {
            if !Self.showsSidebar(collapsed: collapsed) {
                SidebarToggle(collapsed: $collapsed)
                    .padding(.leading, KitMetric.toggleLeft)
                    .padding(.top, toggleTop)
            }
        }
    }
}
#endif
