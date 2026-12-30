import SwiftUI

/// A two-row grid of icon-over-label action buttons (Mac 92 x 38, iPad 100 x 52 touch targets). A menu action opens its items;
/// when the actions outnumber the cells, the last cell becomes More, a menu of the rest. A toggle that is on is tinted with the
/// accent at 18 %; a disabled action shows at 45 % with its reason as help.
public struct CommandCluster: View {
    let actions: [ParalaXAction]
    let columns: Int
    let narrow: Bool
    @Environment(\.horizontalSizeClass) private var sizeClass

    /// `columns`: of the two-row grid (a compact size class has at most two); `narrow`: the Mac's 92 pt cells on iPad.
    public init(_ actions: [ParalaXAction], columns: Int = 3, narrow: Bool = false) {
        self.actions = actions; self.columns = max(columns, 1); self.narrow = narrow  // a zero or negative count is one column
    }

    #if os(macOS)
    /// One cell and the gap between cells.
    public static let cell = CGSize(width: 92, height: 38), spacing: CGFloat = 6
    static let radius: CGFloat = 10, font: CGFloat = 11, icon: CGFloat = 16
    #else
    /// One cell and the gap between cells.
    public static let cell = CGSize(width: 100, height: 52), spacing: CGFloat = 8
    static let radius: CGFloat = 14, font: CGFloat = 12, icon: CGFloat = 18
    #endif
    /// A cell's width; a narrow cluster uses the Mac's 92 pt.
    public static func cellWidth(narrow: Bool) -> CGFloat { narrow ? min(cell.width, 92) : cell.width }
    /// The grid's width for `columns`.
    public static func width(columns: Int, narrow: Bool = false) -> CGFloat {
        let columns = max(columns, 1)
        return CGFloat(columns) * cellWidth(narrow: narrow) + CGFloat(columns - 1) * spacing
    }
    /// Three columns when they fit in `width`, else two, else one.
    public static func columns(fitting width: CGFloat, narrow: Bool = false) -> Int {
        [3, 2].first { Self.width(columns: $0, narrow: narrow) <= width } ?? 1
    }
    /// The cells shown for `columns` x 2: every action when they fit, else the first ones and a More menu of the rest.
    public static func layout(_ actions: [ParalaXAction], columns: Int) -> [Cell] {
        let cells = max(columns, 1) * 2
        guard actions.count > cells else { return actions.map { Cell(action: $0, isMore: false) } }
        return actions.prefix(cells - 1).map { Cell(action: $0, isMore: false) }
            + [Cell(action: ParalaXAction(id: "more", title: "More", systemImage: "ellipsis", subItems: Array(actions.dropFirst(cells - 1))), isMore: true)]
    }

    /// A shown cell; the synthetic More cell's identity cannot collide with an action whose id is "more".
    public struct Cell: Identifiable {
        public let action: ParalaXAction
        public let isMore: Bool
        public var id: String { (isMore ? "more:" : "action:") + action.id }
    }

    public var body: some View {
        let columns = sizeClass == .compact ? min(columns, 2) : columns
        let shown = Self.layout(actions, columns: columns)
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(Self.cellWidth(narrow: narrow)), spacing: Self.spacing), count: min(columns, max(shown.count, 1))),
                  spacing: Self.spacing) {
            ForEach(shown) { entry($0.action) }
        }
        .accessibilityElement(children: .contain).accessibilityIdentifier("command-cluster")
    }

    @ViewBuilder private func entry(_ action: ParalaXAction) -> some View {
        if let items = action.subItems {
            Menu {
                Self.menuItems(items)
            } label: { cell(action, menu: true) }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
            .disabled(!action.isMenuOpenable)
            .help(action.help).accessibilityLabel(action.title).accessibilityHint(action.activeReason ?? "").accessibilityIdentifier("cluster-" + action.id)
        } else {
            let on = action.isOn == true
            Button(action: action.run) { cell(action, on: on) }
                .buttonStyle(.plain).disabled(!action.isEnabled)
                .help(action.help).accessibilityLabel(action.title).accessibilityHint(action.activeReason ?? "").accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier("cluster-" + action.id)
        }
    }

    /// Menu items, a nested menu for an item with sub-items, at any depth.
    static func menuItems(_ items: [ParalaXAction]) -> AnyView {
        AnyView(ForEach(items) { item in
            if let sub = item.subItems { Menu(item.title) { menuItems(sub) }.disabled(!item.isMenuOpenable) } else { button(item) }
        })
    }

    /// A menu item: a checkmark when it is a toggle; a disabled item shows its reason under its title.
    @ViewBuilder private static func button(_ item: ParalaXAction) -> some View {
        if let isOn = item.isOn {
            Toggle(isOn: Binding { isOn } set: { _ in item.run() }) {
                Label { Text(item.title); if let reason = item.activeReason { Text(reason) } } icon: { item.icon }
            }
            .disabled(!item.isEnabled).help(item.help).accessibilityHint(item.activeReason ?? "")
        } else {
            Button(action: item.run) {
                Label { Text(item.title); if let reason = item.activeReason { Text(reason) } } icon: { item.icon }
            }
            .disabled(!item.isEnabled).accessibilityHint(item.activeReason ?? "")
        }
    }

    private func cell(_ action: ParalaXAction, on: Bool = false, menu: Bool = false) -> some View {
        VStack(spacing: 2) {
            // One icon box, so every label sits on the same baseline.
            action.icon.font(.system(size: Self.font + 4)).foregroundStyle(ParalaXTheme.accent).frame(height: Self.icon)
            HStack(spacing: 2) {
                Text(menu ? action.title : action.label).lineLimit(1).minimumScaleFactor(0.85)
                if menu { Image(systemName: "chevron.down").font(.system(size: Self.font - 3, weight: .semibold)).foregroundStyle(.secondary) }
            }
            .font(.system(size: Self.font)).foregroundStyle(.primary)
        }
        .padding(.horizontal, 4)
        .frame(width: Self.cellWidth(narrow: narrow), height: Self.cell.height)
        .background(on ? AnyShapeStyle(ParalaXTheme.accent.opacity(0.18)) : AnyShapeStyle(.background.opacity(0.8)), in: RoundedRectangle(cornerRadius: Self.radius))
        .overlay(RoundedRectangle(cornerRadius: Self.radius).strokeBorder(.separator, lineWidth: 0.5))
        .shadow(color: .black.opacity(0.05), radius: 1, y: 1)
        .contentShape(RoundedRectangle(cornerRadius: Self.radius))
        .opacity((menu ? action.isMenuOpenable : action.isEnabled) ? 1 : 0.45)
    }
}
