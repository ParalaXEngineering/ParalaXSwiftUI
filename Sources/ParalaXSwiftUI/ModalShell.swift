import SwiftUI

/// The content modal's frame: a header (icon tile, title, subtitle, trailing controls), the screen's own body, and a footer of
/// `ModalKeyHint`s and `ModalButtonStyle` buttons. Each screen keeps its `modalSizing`, its actions with their keyboard
/// shortcuts and its dismissal rules; the shell only lays them out.
///
/// On iPhone (iOS, compact width) the sheet is native instead: no footer bar and no key hints, the title inline in a navigation
/// bar, the footer's non-prominent buttons leading and its prominent ones trailing in bold (see `ModalFooterSlot`). A bar item
/// exists only when its slot draws a button, and a cancel button (`role: .cancel`) shows as an xmark and a prominent one as a
/// checkmark, each labelled for accessibility with its text. iPad and
/// Mac keep the footer. On iOS the content sits in the shell's own `NavigationStack` in both size classes (bar hidden on iPad),
/// so a size-class change keeps its state; use `ModalNavigationStack` inside the content, never a plain `NavigationStack`.
public struct ModalShell<Icon: View, Title: View, Trailing: View, Content: View, Footer: View, Bottom: View>: View {
    let subtitle: String
    let icon: Icon
    let title: Title
    let trailing: Trailing
    let content: Content
    let footer: Footer
    let bottom: Bottom
    @ScaledMetric(relativeTo: .headline) private var titleSize = 17
    @ScaledMetric(relativeTo: .caption) private var subtitleSize = 12
    @ScaledMetric(relativeTo: .caption) private var footerSize = 12
    #if os(iOS)
    // iOS only: the size class decides the native iPhone layout; the stack's path is its own or a `ModalNavigationStack`'s.
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var router = ModalStackRouter()
    @State private var ownPath = NavigationPath()
    @State private var filledSlots: Set<ModalFooterSlot> = []
    #endif

    /// A shell whose icon is any view (drawn 24 pt in the accent colour, on a 40 pt tile). `bottom` is the footer's non-button
    /// controls (a counter, a slider, step dots): drawn on iPhone only, once, in a bar under the content. Show the same controls
    /// in `footer` through `ModalBarOnly` to keep them in the footer bar on iPad and Mac.
    public init(subtitle: String, @ViewBuilder icon: () -> Icon, @ViewBuilder title: () -> Title, @ViewBuilder trailing: () -> Trailing = { EmptyView() },
                @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer, @ViewBuilder bottom: () -> Bottom) {
        self.subtitle = subtitle; self.icon = icon(); self.title = title(); self.trailing = trailing(); self.content = content(); self.footer = footer()
        self.bottom = bottom()
    }

    public var body: some View {
        // One tree for both size classes: `content` keeps its place (and its state, focus, tasks and pushed screens) when the
        // width class flips; only the chrome around it switches.
        VStack(spacing: 0) {
            if !compact {
                HStack(spacing: 14) {
                    icon.frame(width: 24, height: 24).foregroundStyle(ParalaXTheme.accent)
                        .frame(width: 40, height: 40).background(ParalaXTheme.field, in: RoundedRectangle(cornerRadius: 11))
                        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(ParalaXTheme.fieldBorder, lineWidth: 0.5))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        title.font(.system(size: titleSize, weight: .semibold)).lineLimit(1).accessibilityAddTraits(.isHeader)
                        Text(subtitle).font(.system(size: subtitleSize)).foregroundStyle(ParalaXTheme.label).lineLimit(1)
                    }
                    Spacer(minLength: 12)
                    trailing
                }
                .padding(.horizontal, 20).padding(.vertical, 14)
                .foregroundStyle(ParalaXTheme.text)
                Divider()
            }
            stack
            if !compact {
                Divider()
                HStack(spacing: 16) { footer }
                    .font(.system(size: footerSize)).foregroundStyle(ParalaXTheme.header)
                    .padding(.leading, 20).padding(.trailing, 16).frame(minHeight: 58)
            }
        }
        .background(ParalaXTheme.modal)
        // No foregroundStyle here: on the content it would override the system button label colours (white on a prominent
        // button, the accent on a bordered one). The header and footer set their own.
    }

    /// The native iPhone layout (iOS, compact width).
    private var compact: Bool {
        #if os(iOS)
        sizeClass == .compact
        #else
        false
        #endif
    }

    #if os(iOS)
    /// iOS only (NavigationStack and the navigation bar modes do not exist on macOS): the content in the shell's own stack, in
    /// both size classes so a size-class change does not rebuild it. Its bar is hidden on iPad; on iPhone it carries the title and
    /// the footer, drawn twice in the bar's two slots (its buttons pick their slot, `ModalFooterSlot`). The stack follows the
    /// path of a `ModalNavigationStack(path:)` inside the content, else its own.
    private var stack: some View {
        NavigationStack(path: router.path ?? $ownPath) {
            VStack(spacing: 0) {
                // The header's controls (a search field) keep a row of their own under the bar.
                if compact, Trailing.self != EmptyView.self {
                    trailing.padding(.horizontal, 16).padding(.vertical, 8)
                    Divider()
                }
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
                if compact, Bottom.self != EmptyView.self {
                    Divider()
                    HStack(spacing: 12) { bottom }.font(.system(size: footerSize)).foregroundStyle(ParalaXTheme.header)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                }
            }
            .background(ParalaXTheme.modal)
            .background {
                // Hidden measurement copies: toolbar content does not propagate preferences, so which slots draw is read here.
                if compact {
                    ZStack {
                        footer.environment(\.modalFooterSlot, .leading)
                        footer.environment(\.modalFooterSlot, .trailing)
                    }
                    .frame(width: 0, height: 0).hidden().accessibilityHidden(true)
                    .onPreferenceChange(ModalFilledSlotsKey.self) { filledSlots = $0 }
                }
            }
            .environment(\.modalStackRouter, router)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(compact ? .automatic : .hidden, for: .navigationBar)
            .toolbar {
                if compact {
                    ToolbarItem(placement: .principal) {
                        VStack(spacing: 0) {
                            title.font(.headline).lineLimit(1).accessibilityAddTraits(.isHeader)
                            Text(subtitle).font(.caption2).foregroundStyle(ParalaXTheme.label).lineLimit(1)
                        }
                    }
                    if filledSlots.contains(.leading) {
                        ToolbarItem(placement: .cancellationAction) {
                            ModalSlotRow() { footer }.environment(\.modalFooterSlot, .leading)
                        }
                    }
                    if filledSlots.contains(.trailing) {
                        ToolbarItem(placement: .confirmationAction) {
                            ModalSlotRow() { footer }.environment(\.modalFooterSlot, .trailing)
                        }
                    }
                }
            }
        }
    }
    #else
    private var stack: some View { content.frame(maxWidth: .infinity, maxHeight: .infinity) }
    #endif
}

/// A navigation-bar slot's row: the footer's pieces side by side at their ideal size. A piece that draws nothing in this slot (a
/// spacer, the other slot's button, key hints) takes no width and no gap, so the one visible label is not padded off-centre.
private struct ModalSlotRow: Layout {
    /// A Spacer reports 8 pt at `.unspecified` but an infinite width when offered infinite width; Text reports its ideal width.
    /// So a piece with a non-finite width there is empty.
    private func widths(_ subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(ProposedViewSize(width: .infinity, height: nil)).width.isFinite ? $0.sizeThatFits(.unspecified) : .zero }
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = widths(subviews).filter { $0.width > 0.5 }
        return CGSize(width: sizes.reduce(0) { $0 + $1.width } + 12 * CGFloat(max(sizes.count - 1, 0)), height: sizes.map(\.height).max() ?? 0)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (view, size) in zip(subviews, widths(subviews)) {
            guard size.width > 0.5 else { view.place(at: bounds.origin, proposal: .zero); continue }
            view.place(at: CGPoint(x: x, y: bounds.midY - size.height / 2), proposal: ProposedViewSize(size)); x += size.width + 12
        }
    }
}

/// Where a modal footer is drawn. `ModalShell` draws its footer once in `.bar` (iPad, Mac), or on iPhone twice: `.leading` and
/// `.trailing` in the navigation bar. `ModalButtonStyle` draws a non-prominent button only in `.leading` and a prominent one only
/// in `.trailing`, as an icon when it is a cancel button (`role: .cancel`, xmark) or prominent (checkmark) and as its text
/// otherwise; the shell adds a bar item only for a slot where some button draws. `ModalKeyHint` draws nothing outside `.bar`. A footer view of your own that should not appear in both slots
/// reads this value.
public enum ModalFooterSlot: Hashable, Sendable {
    /// The footer bar under the content.
    case bar
    /// The navigation bar's leading item (cancel and secondary actions).
    case leading
    /// The navigation bar's trailing item (the default action).
    case trailing
}

extension EnvironmentValues {
    /// The slot the footer is being drawn in (`.bar` outside an iPhone `ModalShell`).
    @Entry public var modalFooterSlot: ModalFooterSlot = .bar
}

extension ModalShell where Bottom == EmptyView {
    /// A shell whose icon is any view and with no `bottom` controls.
    public init(subtitle: String, @ViewBuilder icon: () -> Icon, @ViewBuilder title: () -> Title, @ViewBuilder trailing: () -> Trailing = { EmptyView() },
                @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(subtitle: subtitle, icon: icon, title: title, trailing: trailing, content: content, footer: footer, bottom: { EmptyView() })
    }
}

extension ModalShell where Icon == Image {
    /// A shell with an SF Symbol icon (`bottom` as in the general initializer).
    public init(systemImage: String, subtitle: String, @ViewBuilder title: () -> Title, @ViewBuilder trailing: () -> Trailing = { EmptyView() },
                @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer, @ViewBuilder bottom: () -> Bottom) {
        self.init(subtitle: subtitle, icon: { Image(systemName: systemImage) }, title: title, trailing: trailing, content: content, footer: footer, bottom: bottom)
    }
}

extension ModalShell where Icon == Image, Bottom == EmptyView {
    /// A shell with an SF Symbol icon and no `bottom` controls.
    public init(systemImage: String, subtitle: String, @ViewBuilder title: () -> Title, @ViewBuilder trailing: () -> Trailing = { EmptyView() },
                @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(subtitle: subtitle, icon: { Image(systemName: systemImage) }, title: title, trailing: trailing, content: content, footer: footer, bottom: { EmptyView() })
    }
}

/// Footer controls that are not buttons (counter, slider, step dots), drawn inline in the footer bar (iPad, Mac) and nowhere in
/// an iPhone navigation bar; pass the same controls as the shell's `bottom` to show them on iPhone.
public struct ModalBarOnly<Content: View>: View {
    let content: Content
    @Environment(\.modalFooterSlot) private var slot
    public init(@ViewBuilder _ content: () -> Content) { self.content = content() }
    @ViewBuilder public var body: some View { if slot == .bar { content } }
}

/// A `NavigationStack` for a screen inside a `ModalShell`: a plain one on Mac, and on iOS (where the shell already holds a stack)
/// just the content, so its `navigationDestination`s and pushed screens live in the shell's stack.
public struct ModalNavigationStack<Content: View>: View {
    let path: Binding<NavigationPath>?
    let content: Content
    @Environment(\.modalStackRouter) private var router
    public init(@ViewBuilder _ content: () -> Content) { self.path = nil; self.content = content() }
    /// With a path that drives the stack and pops it, the shell's stack on iOS (both size classes) or its own on Mac.
    public init(path: Binding<NavigationPath>, @ViewBuilder _ content: () -> Content) { self.path = path; self.content = content() }
    @ViewBuilder public var body: some View {
        if let router {
            // Not cleared on disappear: the root disappears on every push, and clearing would pop the stack.
            // ponytail: the last path registered wins for the shell's lifetime (one path per shell); unregister if a shell ever swaps paths.
            content.onAppear { if let path { router.path = path } }
        } else if let path { NavigationStack(path: path) { content } } else { NavigationStack { content } }
    }
}

/// The iOS shell stack's path source: set by a `ModalNavigationStack(path:)` in the content.
@MainActor @Observable final class ModalStackRouter {
    var path: Binding<NavigationPath>?
}

extension EnvironmentValues {
    /// The shell's stack router inside its root screen (nil outside an iOS `ModalShell`).
    @Entry var modalStackRouter: ModalStackRouter? = nil
}

/// The slots in which a `ModalButtonStyle` button drew (iPhone navigation bar); read by the shell to add only filled bar items.
private struct ModalFilledSlotsKey: PreferenceKey {
    static let defaultValue: Set<ModalFooterSlot> = []
    static func reduce(value: inout Set<ModalFooterSlot>, nextValue: () -> Set<ModalFooterSlot>) { value.formUnion(nextValue()) }
}

/// The shell's footer buttons: a 32 pt capsule, accent-filled with white semibold text when `prominent` (the default action).
/// In an iPhone navigation bar (`ModalFooterSlot`) a plain accent label instead, bold when `prominent`, drawn only in its own slot:
/// a `role: .cancel` button there is an xmark and a prominent one a checkmark (the text stays its accessibility label).
public struct ModalButtonStyle: ButtonStyle {
    let prominent: Bool
    @Environment(\.isEnabled) private var enabled
    @Environment(\.modalFooterSlot) private var slot
    @ScaledMetric(relativeTo: .body) private var size = 13
    @ScaledMetric(relativeTo: .body) private var height = 32
    /// `prominent`: the default action.
    public init(prominent: Bool = false) { self.prominent = prominent }
    @ViewBuilder public func makeBody(configuration: Configuration) -> some View {
        switch slot {
        case .bar:
            configuration.label.font(.system(size: size, weight: prominent ? .semibold : .regular))
                .foregroundStyle(prominent ? Color.white : ParalaXTheme.text)
                .padding(.horizontal, 18).frame(minHeight: height)
                .background(prominent ? AnyShapeStyle(ParalaXTheme.accentFill) : AnyShapeStyle(ParalaXTheme.track), in: Capsule())
                .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
        case .leading where !prominent, .trailing where prominent:
            Group {
                if prominent { Image(systemName: "checkmark").fontWeight(.bold).accessibilityRepresentation { configuration.label } }
                else if configuration.role == .cancel { Image(systemName: "xmark").accessibilityRepresentation { configuration.label } }
                else { configuration.label.font(.body) }
            }
            .foregroundStyle(ParalaXTheme.accent)
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
            .preference(key: ModalFilledSlotsKey.self, value: [slot])
        default:
            // The other slot owns this button: no label, so no size and no hit area.
            EmptyView()
        }
    }
}

/// A non-modal accent capsule button: 30 pt high, white 13 pt semibold label on `accentFill`.
public struct CapsuleButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    @ScaledMetric(relativeTo: .body) private var size = 13
    @ScaledMetric(relativeTo: .body) private var height = 30
    /// The default capsule.
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: size, weight: .semibold)).foregroundStyle(Color.white)
            .padding(.horizontal, 16).frame(minHeight: height)
            .background(ParalaXTheme.accentFill, in: Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
    }
}

/// A footer key hint: the key in an 11 pt chip, then what it does. Drawn in the footer bar only (not in an iPhone navigation bar).
public struct ModalKeyHint: View {
    let key: String
    let text: String
    @Environment(\.modalFooterSlot) private var slot
    @ScaledMetric(relativeTo: .caption) private var keySize = 11
    /// `ModalKeyHint("Esc", "Cancel")`.
    public init(_ key: String, _ text: String) { self.key = key; self.text = text }
    @ViewBuilder public var body: some View {
        if slot == .bar {
            HStack(spacing: 5) {
                Text(key).font(.system(size: keySize)).padding(.horizontal, 6).padding(.vertical, 1).background(ParalaXTheme.track, in: RoundedRectangle(cornerRadius: 5))
                Text(text)
            }
        }
    }
}
