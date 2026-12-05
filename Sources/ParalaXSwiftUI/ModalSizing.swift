import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// The one size rule for content modals. Confirmations, alerts, file pickers and popovers keep their native sizing.
public struct ModalLayout: Sendable, Equatable {
    /// Never smaller than this, unless the window itself is.
    public var minSize: CGSize
    /// Content that cannot use more width.
    public var maxWidth: CGFloat? = nil
    /// Under this granted width the view uses its stacked layout (`\.modalWidth`).
    public var stackedBelow: CGFloat = 0

    /// A custom rule; prefer the presets.
    public init(minSize: CGSize, maxWidth: CGFloat? = nil, stackedBelow: CGFloat = 0) {
        self.minSize = minSize; self.maxWidth = maxWidth; self.stackedBelow = stackedBelow
    }

    /// 85 % x 88 % of the presenting window's content, clamped to [min, max] and to the window.
    public func size(in window: CGSize) -> CGSize {
        CGSize(width: min(window.width, max(minSize.width, min(maxWidth ?? .infinity, window.width * 0.85))),
               height: min(window.height, max(minSize.height, window.height * 0.88)))
    }

    /// Dialogs of fields and short lists.
    public static let form = ModalLayout(minSize: CGSize(width: 360, height: 420), maxWidth: 720)
    /// Tables and canvases that use every point.
    public static let wide = ModalLayout(minSize: CGSize(width: 400, height: 300))
    /// A properties modal (board width 480, at most 560).
    public static let properties = ModalLayout(minSize: CGSize(width: 360, height: 420), maxWidth: 560)
    /// Three columns from 1000 pt, stacked below (Swiftium's Place Part).
    public static let placePart = ModalLayout(minSize: CGSize(width: 360, height: 420), stackedBelow: 1000)
}

extension EnvironmentValues {
    /// The width `modalSizing` granted the modal (nil outside one).
    @Entry public var modalWidth: CGFloat?
}

extension View {
    /// Sizes a sheet's content by `ModalLayout`: an explicit frame on Mac (a sheet ignores ideal sizes), a presentation sizing
    /// on iPad that follows rotation and window resizing.
    public func modalSizing(_ layout: ModalLayout) -> some View { modifier(ModalSizing(layout: layout)) }
}

private struct ModalSizing: ViewModifier {
    let layout: ModalLayout
    #if os(macOS)
    @State private var parent = ModalSizing.presentingWindow()
    @State private var windowSize: CGSize?
    @State private var sheet: NSWindow?
    /// The sheet's own rows outside the content frame (a toolbar's Cancel/Done bar), so the whole sheet keeps the rule.
    @State private var chrome: CGFloat = 0
    func body(content: Content) -> some View {
        let size = layout.size(in: windowSize ?? parent?.contentLayoutRect.size ?? CGSize(width: 1440, height: 900))
        let height = size.height - chrome
        content.environment(\.modalWidth, size.width).frame(width: size.width, height: height, alignment: .top)
            .background(SheetParentProbe { found, presenting in
                sheet = found; parent = presenting; windowSize = presenting.contentLayoutRect.size
                chrome = max(0, found.contentLayoutRect.height - height)
            })
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResizeNotification)) { note in
                guard let window = note.object as? NSWindow else { return }
                if window === parent { windowSize = window.contentLayoutRect.size }
                if window === sheet { chrome = max(0, window.contentLayoutRect.height - height) }
            }
    }
    /// The first guess before the sheet is attached: the document window under the key sheet (sheets on sheets walk up).
    static func presentingWindow() -> NSWindow? {
        var window = NSApp.keyWindow ?? NSApp.mainWindow
        while let parent = window?.sheetParent { window = parent }
        return window
    }
    #else
    /// What the sheet adds to the proposed height (20 pt on iPadOS 26), measured once so the whole sheet keeps the rule.
    @State private var chrome: CGFloat?
    /// The presenting window's size, from the probe, and the sheet's last height with the height it was laid out for.
    @State private var window: CGSize?
    @State private var height: (value: CGFloat, proposed: CGFloat)?
    func body(content: Content) -> some View {
        let size = layout.size(in: window ?? WindowProbe.keyWindowSize)
        let proposed = CGSize(width: size.width, height: size.height - (chrome ?? 0))
        GeometryReader { content.environment(\.modalWidth, $0.size.width).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top) }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = ($0, proposed.height); calibrate(proposed.height) }
            .background(WindowProbe { window = $0; calibrate(layout.size(in: $0).height) })
            // A new ideal size makes SwiftUI query the sizing again (it does not when the window only grows).
            .frame(idealWidth: proposed.width, idealHeight: proposed.height)
            .presentationSizing(WindowFraction(size: proposed))
    }
    /// Once, on the presenting window's size, from a sheet laid out for that same height: one laid out for the first-frame
    /// guess (the key window's) may be clamped by the smaller presenting window to within 60 pt of it, which is not chrome.
    /// A shorter sheet is the keyboard's avoidance or a clamp.
    private func calibrate(_ proposed: CGFloat) {
        guard chrome == nil, window != nil, let height, abs(height.proposed - proposed) < 0.5, height.value >= proposed,
              height.value - proposed < 60 else { return }
        chrome = height.value - proposed
    }
    #endif
}

#if os(macOS)
/// Reports the window the sheet is attached to, once it is.
private struct SheetParentProbe: NSViewRepresentable {
    let found: @MainActor (_ sheet: NSWindow, _ presenting: NSWindow) -> Void
    func makeNSView(context: Context) -> Probe { Probe() }
    func updateNSView(_ view: Probe, context: Context) { view.found = found }
    final class Probe: NSView {
        var found: (@MainActor (NSWindow, NSWindow) -> Void)?
        override func viewDidMoveToWindow() {
            // The sheet begins after its content joins the window.
            DispatchQueue.main.async { [weak self] in
                guard let sheet = self?.window, var window = sheet.sheetParent else { return }
                while let parent = window.sheetParent { window = parent }
                self?.found?(sheet, window)
            }
        }
    }
}
#else
/// The context gives no container size: the modifier passes the presenting window's (rotation, Split View, Stage Manager).
private struct WindowFraction: PresentationSizing {
    let size: CGSize
    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { ProposedViewSize(size) }
}

/// Reports its window's bounds, then each change of them.
private struct WindowProbe: UIViewRepresentable {
    let changed: @MainActor (CGSize) -> Void
    /// The first frames come before the probe joins a window: the key window's size, corrected as soon as it reports.
    @MainActor static var keyWindowSize: CGSize {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        return (windows.first(where: \.isKeyWindow) ?? windows.first)?.bounds.size ?? CGSize(width: 1180, height: 820)
    }
    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ view: Probe, context: Context) { view.changed = changed }
    final class Probe: UIView {
        var changed: (@MainActor (CGSize) -> Void)?
        private var observation: NSKeyValueObservation?
        override func didMoveToWindow() {
            observation = window?.layer.observe(\.bounds, options: [.initial, .new]) { [weak self] _, _ in
                DispatchQueue.main.async { self?.report() }
            }
        }
        private func report() { if let window { changed?(window.bounds.size) } }
    }
}
#endif
