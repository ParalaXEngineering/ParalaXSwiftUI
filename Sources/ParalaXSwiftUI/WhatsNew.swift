import SwiftUI

/// One row of a What's New sheet. The host passes localized strings; the package owns none.
public struct WhatsNewItem: Identifiable, Hashable, Sendable {
    public var id: String { title }
    public let symbol: String
    public let title: String
    public let description: String
    /// `symbol` is an SF Symbol name.
    public init(symbol: String, title: String, description: String) {
        self.symbol = symbol; self.title = title; self.description = description
    }
}

/// The show-once-per-version rule of the What's New sheet.
public enum WhatsNew {
    /// The UserDefaults key holding the last version whose sheet was shown (or skipped on a fresh install).
    public static let defaultKey = "paralax.whatsNew.lastSeenVersion"
    /// What to do at launch.
    public enum Decision: Equatable, Sendable { case show, storeSilently, skip }

    /// Pure: show once per version after an update; never while the host is in its first-launch flow (`isFirstLaunch` stores
    /// silently whatever `lastSeen` is). Versions compare numerically (2026.10.10 is newer than 2026.10.9). A missing `lastSeen`
    /// on a non-first launch is an update from a build without the sheet.
    public static func decide(current: String, lastSeen: String?, isFirstLaunch: Bool) -> Decision {
        guard !current.isEmpty else { return .skip }
        if isFirstLaunch { return .storeSilently }
        guard let lastSeen else { return .show }
        return lastSeen.compare(current, options: .numeric) == .orderedAscending ? .show : .skip
    }
}

/// The sheet content: large title, rows of symbol, title and description, and a Continue button pinned at the bottom.
public struct WhatsNewView: View {
    let title: String, subtitle: String?, continueTitle: String, items: [WhatsNewItem], onContinue: () -> Void
    @ScaledMetric private var symbolWidth: CGFloat = 44

    /// `title`, `subtitle` and `continueTitle` are already localized. `subtitle` is an optional caption under the title (for example the version).
    public init(title: String, subtitle: String? = nil, continueTitle: String, items: [WhatsNewItem], onContinue: @escaping () -> Void) {
        self.title = title; self.subtitle = subtitle; self.continueTitle = continueTitle; self.items = items; self.onContinue = onContinue
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 8) {
                    Text(verbatim: title).font(.largeTitle.bold()).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(verbatim: subtitle).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                }
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(items) { item in
                        HStack(alignment: .top, spacing: 16) {
                            Image(systemName: item.symbol).font(.title).foregroundStyle(ParalaXTheme.accent)
                                .frame(width: symbolWidth).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: item.title).font(.headline)
                                Text(verbatim: item.description).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            .frame(maxWidth: 480).padding(.horizontal, 32).padding(.top, 44).padding(.bottom, 16).frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: onContinue) { Text(verbatim: continueTitle).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.large).tint(ParalaXTheme.accentFill)
                .keyboardShortcut(.defaultAction)
                .frame(maxWidth: 480).padding(.horizontal, 32).padding(.vertical, 16).frame(maxWidth: .infinity)
                .background(.bar)
        }
        .modalSizing(.properties)
    }
}

extension View {
    /// Presents `WhatsNewView` once after an update to `version` (see `WhatsNew.decide`). The version is stored at once, so any
    /// dismissal counts as seen. Pass `isFirstLaunch` true while the host's first-launch flow (onboarding) is up: the version is stored without showing, whatever was stored before.
    public func whatsNew(version: String, title: String, subtitle: String? = nil, continueTitle: String, items: [WhatsNewItem],
                         isFirstLaunch: Bool, defaultsKey: String = WhatsNew.defaultKey,
                         defaults: UserDefaults = .standard) -> some View {
        modifier(WhatsNewModifier(version: version, title: title, subtitle: subtitle, continueTitle: continueTitle, items: items,
                                  isFirstLaunch: isFirstLaunch, defaultsKey: defaultsKey, defaults: defaults))
    }
}

private struct WhatsNewModifier: ViewModifier {
    let version: String, title: String, subtitle: String?, continueTitle: String, items: [WhatsNewItem]
    let isFirstLaunch: Bool, defaultsKey: String
    // ponytail: UserDefaults is not Sendable-annotated; it is thread-safe and only used on the main actor here.
    nonisolated(unsafe) let defaults: UserDefaults
    @State private var presented = false
    @State private var decided = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard !decided else { return }
                decided = true
                let decision = WhatsNew.decide(current: version, lastSeen: defaults.string(forKey: defaultsKey), isFirstLaunch: isFirstLaunch)
                if decision != .skip { defaults.set(version, forKey: defaultsKey) }
                presented = decision == .show
            }
            .sheet(isPresented: $presented) {
                WhatsNewView(title: title, subtitle: subtitle, continueTitle: continueTitle, items: items) { presented = false }
            }
    }
}

#Preview {
    WhatsNewView(title: "What's New", subtitle: "Version 2026.12.1", continueTitle: "Continue", items: [
        WhatsNewItem(symbol: "map", title: "Split layout", description: "List and detail side by side on iPad."),
        WhatsNewItem(symbol: "tag", title: "Tags", description: "Organize stops with tags."),
        WhatsNewItem(symbol: "tv", title: "Apple TV", description: "Browse your trips on the big screen."),
        WhatsNewItem(symbol: "moon", title: "Dark mode", description: "Every screen follows the system appearance."),
    ]) {}
}
