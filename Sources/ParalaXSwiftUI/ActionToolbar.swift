import SwiftUI

/// Groups of `ParalaXAction` as native toolbar items, for SwiftUI's own `.toolbar`. Icon only unless a title is asked for; a menu
/// action opens its items, a choice shows its values, a toggle draws its state. Groups sit apart on macOS 26 / iOS 26; an empty group draws nothing.
public struct ActionToolbar: ToolbarContent {
    let groups: [[ParalaXAction]]
    let showsTitles: Bool
    let compact: Bool

    /// `showsTitles`: the default for actions whose own `showsTitle` is nil; `compact`: the bottom bar on iOS (pass
    /// `horizontalSizeClass == .compact`), no effect on macOS.
    public init(_ groups: [[ParalaXAction]], showsTitles: Bool = false, compact: Bool = false) {
        self.groups = Self.shown(groups); self.showsTitles = showsTitles; self.compact = compact
    }

    /// The groups that draw something.
    static func shown(_ groups: [[ParalaXAction]]) -> [[ParalaXAction]] { groups.filter { !$0.isEmpty } }
    /// The action's own choice, else the toolbar's.
    static func showsTitle(_ action: ParalaXAction, default showsTitles: Bool) -> Bool { action.showsTitle ?? showsTitles }

    static func identifier(_ action: ParalaXAction) -> String { action.accessibilityID ?? "toolbar-" + action.id }
    /// The id of the present value of a choice; picking another value runs it, picking the present one does nothing.
    static func selection(_ values: [ParalaXAction]) -> Binding<String?> {
        Binding { values.first { $0.isOn == true }?.id } set: { id in values.first { $0.id == id && $0.isOn != true }?.run() }
    }

    private var placement: ToolbarItemPlacement {
        #if os(iOS)
        compact ? .bottomBar : .primaryAction
        #else
        .primaryAction
        #endif
    }

    /// A place for each group, not a `ForEach`: on iOS a toolbar never draws an item of a `ForEach` again while its id stays, so its
    /// buttons would keep their first state.
    // ponytail: ten groups at most, more than a bar has room for; add a place if an app needs it.
    public var body: some ToolbarContent {
        place(0); place(1); place(2); place(3); place(4)
        place(5); place(6); place(7); place(8); place(9)
    }

    @ToolbarContentBuilder private func place(_ index: Int) -> some ToolbarContent {
        if groups.indices.contains(index) {
            if index > 0, #available(iOS 26, macOS 26, *) { ToolbarSpacer(.fixed, placement: placement) }
            ToolbarItemGroup(placement: placement) { ForEach(groups[index]) { item($0) } }
        }
    }

    private func item(_ action: ParalaXAction) -> some View {
        control(action)
            .disabled(action.subItems == nil ? !action.isEnabled : !action.isMenuOpenable)
            .help(action.help).accessibilityLabel(action.title).accessibilityHint(action.activeReason ?? "")
            .accessibilityIdentifier(Self.identifier(action))
    }

    @ViewBuilder private func control(_ action: ParalaXAction) -> some View {
        if let items = action.subItems, let choice = action.choice {
            picker(action, items, choice)
        } else if let items = action.subItems {
            Menu { CommandCluster.menuItems(items) } label: { label(action) }
        } else if let isOn = action.isOn {
            Toggle(isOn: Binding { isOn } set: { _ in action.run() }) { label(action) }.toggleStyle(.button)
        } else {
            Button(action: action.run) { label(action) }
        }
    }

    // ponytail: a disabled value stays pickable, a native segmented picker disables only as a whole; draw own segments if an app needs it.
    @ViewBuilder private func picker(_ action: ParalaXAction, _ values: [ParalaXAction], _ choice: ParalaXAction.Choice) -> some View {
        let picker = Picker(action.title, selection: Self.selection(values)) {
            ForEach(values) { value in
                if choice == .icons {
                    value.icon.accessibilityLabel(value.title).help(value.help).tag(Optional(value.id))
                } else {
                    Text(value.title).tag(Optional(value.id))
                }
            }
        }
        if choice == .menu { picker.pickerStyle(.menu).fixedSize() } else { picker.pickerStyle(.segmented).fixedSize() }
    }

    @ViewBuilder private func label(_ action: ParalaXAction) -> some View {
        let label = Label { Text(action.title) } icon: { action.icon }
        if Self.showsTitle(action, default: showsTitles) {
            #if os(iOS)
            // A bar on iOS draws the icon alone of any label, whatever its style.
            HStack { action.icon; Text(action.title) }
            #else
            label.labelStyle(.titleAndIcon)
            #endif
        } else {
            label.labelStyle(.iconOnly)
        }
    }
}
