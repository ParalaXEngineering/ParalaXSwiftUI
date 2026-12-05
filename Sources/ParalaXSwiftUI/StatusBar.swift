import SwiftUI

/// The 28 pt bottom strip of a window: leading content, the running task when there is one, then trailing text.
public struct StatusBar<Leading: View>: View {
    private let trailing: String
    private let progress: String?
    private let leading: Leading

    /// `progress` names the running task, shown with a spinner after `leading`; nil hides the slot.
    public init(trailing: String = "", progress: String? = nil, @ViewBuilder leading: () -> Leading) {
        self.trailing = trailing
        self.progress = progress
        self.leading = leading()
    }

    public var body: some View {
        HStack(spacing: 18) {
            leading
            if let progress {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(progress).foregroundStyle(ParalaXTheme.label)
                }
                .accessibilityElement(children: .combine)
            }
            Spacer(minLength: 0)
            Text(trailing).foregroundStyle(ParalaXTheme.label)
        }
        .font(.system(size: 12)).lineLimit(1)
        .padding(.horizontal, 14).frame(height: 28)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

public extension StatusBar where Leading == EmptyView {
    /// A bar with no leading content.
    init(trailing: String = "", progress: String? = nil) {
        self.init(trailing: trailing, progress: progress) { EmptyView() }
    }
}
