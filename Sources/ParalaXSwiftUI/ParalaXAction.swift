import SwiftUI

/// One action of a `CommandCluster` or an `ActionToolbar` (or of their menus). The app builds it from its own command type on each
/// render, so the state (`isEnabled`, `isOn`, `disabledReason`) is a plain value and `run` captures whatever context it needs.
public struct ParalaXAction: Identifiable {
    /// How an `ActionToolbar` draws `subItems` that are the values of one choice, of which the one with `isOn` is the present value.
    public enum Choice: Sendable {
        /// Segments with the items' titles, whatever `showsTitle` says.
        case titles
        /// Segments with the items' icons; the title is the accessibility label and the help of each.
        case icons
        /// A menu that shows the title of the present value.
        case menu
    }

    /// Stable id; the accessibility identifier is `"cluster-" + id` in a cluster, `"toolbar-" + id` in a toolbar.
    public var id: String
    /// Full title: menus, help and accessibility.
    public var title: String
    /// The short label under a cluster cell's icon (defaults to `title`).
    public var label: String
    /// The icon view (an SF Symbol by default).
    public var icon: AnyView
    /// Whether it can run now.
    public var isEnabled: Bool
    /// A toggle's state (cell tint, menu checkmark); nil when it is not a toggle.
    public var isOn: Bool?
    /// Why it is disabled: shown as help and accessibility hint, and as a menu item's subtitle.
    public var disabledReason: String?
    /// A menu's items; nil for a plain action.
    public var subItems: [ParalaXAction]?
    /// Whether an `ActionToolbar` shows the title beside the icon; nil follows the toolbar's `showsTitles`.
    public var showsTitle: Bool?
    /// Draws `subItems` as a choice of values in an `ActionToolbar`; nil = a menu of actions. Picking a value calls its `run`.
    public var choice: Choice?
    /// The help text in place of the title, such as "Units (Q)".
    public var helpText: String?
    /// The accessibility identifier in an `ActionToolbar`; nil = `"toolbar-" + id`.
    public var accessibilityID: String?
    /// What it does (ignored for a menu).
    public var run: @MainActor () -> Void

    /// An action with an SF Symbol icon.
    public init(id: String, title: String, label: String? = nil, systemImage: String = "circle", isEnabled: Bool = true, isOn: Bool? = nil,
                disabledReason: String? = nil, subItems: [ParalaXAction]? = nil, showsTitle: Bool? = nil,
                choice: Choice? = nil, helpText: String? = nil, accessibilityID: String? = nil, run: @escaping @MainActor () -> Void = {}) {
        self.init(id: id, title: title, label: label, icon: Image(systemName: systemImage), isEnabled: isEnabled, isOn: isOn,
                  disabledReason: disabledReason, subItems: subItems, showsTitle: showsTitle, choice: choice,
                  helpText: helpText, accessibilityID: accessibilityID, run: run)
    }

    /// An action with any icon view (an asset image, a custom drawing).
    public init(id: String, title: String, label: String? = nil, icon: some View, isEnabled: Bool = true, isOn: Bool? = nil,
                disabledReason: String? = nil, subItems: [ParalaXAction]? = nil, showsTitle: Bool? = nil,
                choice: Choice? = nil, helpText: String? = nil, accessibilityID: String? = nil, run: @escaping @MainActor () -> Void = {}) {
        self.id = id; self.title = title; self.label = label ?? title; self.icon = AnyView(icon); self.isEnabled = isEnabled; self.isOn = isOn
        self.disabledReason = disabledReason; self.subItems = subItems; self.showsTitle = showsTitle
        self.choice = choice; self.helpText = helpText; self.accessibilityID = accessibilityID; self.run = run
    }

    /// The reason, only while disabled.
    public var activeReason: String? { isEnabled ? nil : disabledReason }
    /// Help text: `helpText` or the title, then the reason while disabled.
    public var help: String { activeReason.map { "\(helpText ?? title): \($0)" } ?? helpText ?? title }
    /// A menu opens while it is enabled and holds a submenu, an enabled item, or a disabled item with a reason (so the reasons stay readable).
    public var isMenuOpenable: Bool { isEnabled && (subItems?.contains { $0.subItems != nil || $0.isEnabled || $0.disabledReason != nil } ?? false) }
}
