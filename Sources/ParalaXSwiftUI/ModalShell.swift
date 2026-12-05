import SwiftUI

/// The content modal's frame: a header (icon tile, title, subtitle, trailing controls), the screen's own body, and a footer of
/// `ModalKeyHint`s and `ModalButtonStyle` buttons. Each screen keeps its `modalSizing`, its actions with their keyboard
/// shortcuts and its dismissal rules; the shell only lays them out.
public struct ModalShell<Icon: View, Title: View, Trailing: View, Content: View, Footer: View>: View {
    let subtitle: String
    let icon: Icon
    let title: Title
    let trailing: Trailing
    let content: Content
    let footer: Footer

    /// A shell whose icon is any view (drawn 24 pt in the accent colour, on a 40 pt tile).
    public init(subtitle: String, @ViewBuilder icon: () -> Icon, @ViewBuilder title: () -> Title, @ViewBuilder trailing: () -> Trailing = { EmptyView() },
                @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.subtitle = subtitle; self.icon = icon(); self.title = title(); self.trailing = trailing(); self.content = content(); self.footer = footer()
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                icon.frame(width: 24, height: 24).foregroundStyle(ParalaXTheme.accent)
                    .frame(width: 40, height: 40).background(ParalaXTheme.field, in: RoundedRectangle(cornerRadius: 11))
                    .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(ParalaXTheme.fieldBorder, lineWidth: 0.5))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    title.font(.system(size: 17, weight: .semibold)).lineLimit(1).accessibilityAddTraits(.isHeader)
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(ParalaXTheme.label).lineLimit(1)
                }
                Spacer(minLength: 12)
                trailing
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()
            content.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            HStack(spacing: 16) { footer }
                .font(.system(size: 12)).foregroundStyle(ParalaXTheme.header)
                .padding(.leading, 20).padding(.trailing, 16).frame(height: 58)
        }
        .background(ParalaXTheme.modal)
        .foregroundStyle(ParalaXTheme.text)
    }
}

extension ModalShell where Icon == Image {
    /// A shell with an SF Symbol icon.
    public init(systemImage: String, subtitle: String, @ViewBuilder title: () -> Title, @ViewBuilder trailing: () -> Trailing = { EmptyView() },
                @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(subtitle: subtitle, icon: { Image(systemName: systemImage) }, title: title, trailing: trailing, content: content, footer: footer)
    }
}

/// The shell's footer buttons: a 32 pt capsule, accent-filled with white semibold text when `prominent` (the default action).
public struct ModalButtonStyle: ButtonStyle {
    let prominent: Bool
    @Environment(\.isEnabled) private var enabled
    /// `prominent`: the default action.
    public init(prominent: Bool = false) { self.prominent = prominent }
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: prominent ? .semibold : .regular))
            .foregroundStyle(prominent ? Color.white : ParalaXTheme.text)
            .padding(.horizontal, 18).frame(height: 32)
            .background(prominent ? AnyShapeStyle(ParalaXTheme.accentFill) : AnyShapeStyle(ParalaXTheme.track), in: Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
    }
}

/// A non-modal accent capsule button: 30 pt high, white 13 pt semibold label on `accentFill`.
public struct CapsuleButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    /// The default capsule.
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.white)
            .padding(.horizontal, 16).frame(height: 30)
            .background(ParalaXTheme.accentFill, in: Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
    }
}

/// A footer key hint: the key in an 11 pt chip, then what it does.
public struct ModalKeyHint: View {
    let key: String
    let text: String
    /// `ModalKeyHint("Esc", "Cancel")`.
    public init(_ key: String, _ text: String) { self.key = key; self.text = text }
    public var body: some View {
        HStack(spacing: 5) {
            Text(key).font(.system(size: 11)).padding(.horizontal, 6).padding(.vertical, 1).background(ParalaXTheme.track, in: RoundedRectangle(cornerRadius: 5))
            Text(text)
        }
    }
}
