import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// The shared look (Swiftium's `Inspector` palette): light/dark colour tokens and the form metrics. One accent for every app.
public enum ParalaXTheme {
    /// A colour that follows the appearance: `light` and `dark` as 0xRRGGBB, each with its own alpha.
    public static func dynamic(_ light: UInt32, _ dark: UInt32, _ lightAlpha: Double = 1, _ darkAlpha: Double = 1) -> Color {
        func rgb(_ v: UInt32, _ a: Double) -> (Double, Double, Double, Double) { (Double(v >> 16 & 0xFF) / 255, Double(v >> 8 & 0xFF) / 255, Double(v & 0xFF) / 255, a) }
        let l = rgb(light, lightAlpha), d = rgb(dark, darkAlpha)
        #if os(macOS)
        return Color(NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(srgbRed: d.0, green: d.1, blue: d.2, alpha: d.3) : NSColor(srgbRed: l.0, green: l.1, blue: l.2, alpha: l.3) })
        #else
        return Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: d.0, green: d.1, blue: d.2, alpha: d.3) : UIColor(red: l.0, green: l.1, blue: l.2, alpha: l.3) })
        #endif
    }
    /// Side panels and inspectors.
    public static let panel = dynamic(0xF4F4F5, 0x252527)
    /// The modal shell's background.
    public static let modal = dynamic(0xFAFAFC, 0x1E1E20)
    /// Hairlines between rows.
    public static let separator = dynamic(0, 0xFFFFFF, 0.1, 0.1)
    /// Body text.
    public static let text = dynamic(0x1D1D1F, 0xECECEE)
    /// Field labels and subtitles.
    public static let label = dynamic(0x66666B, 0xA3A3A8)
    /// Section headers and footer text.
    public static let header = dynamic(0x3C3C40, 0xD4D4D8)
    /// Text fields and icon tiles.
    public static let field = dynamic(0xFFFFFF, 0x1C1C1E)
    /// A field's border.
    public static let fieldBorder = dynamic(0, 0xFFFFFF, 0.16, 0.14)
    /// Bordered buttons.
    public static let button = dynamic(0xFFFFFF, 0x3A3A3D)
    /// Capsule buttons and key chips (secondary fills).
    public static let track = dynamic(0, 0xFFFFFF, 0.07, 0.08)
    /// A segmented control's selected segment.
    public static let segment = dynamic(0xFFFFFF, 0x5E5E62)
    /// The single accent of every ParalaX app.
    public static let accent = dynamic(0x0A63D6, 0x3D8BFF)
    /// The fill behind white text (prominent buttons). Dark is deeper than `accent` because white on #3D8BFF is only ~3.4:1; white on #1F6FE5 is ~4.7:1.
    public static let accentFill = dynamic(0x0A63D6, 0x1F6FE5)
    /// A selected row. Dark is the accent at 20 %, #24344D over `modal` (Swiftium's value).
    public static let tint = dynamic(0xE2ECFB, 0x3D8BFF, 1, 0.2)
    /// Alternate table rows.
    public static let zebra = dynamic(0, 0xFFFFFF, 0.035, 0.04)
    /// Warnings.
    public static let warning = dynamic(0xC85A00, 0xFF9F0A)
    /// Errors and destructive actions.
    public static let danger = dynamic(0xD70015, 0xFF453A)
    /// Success marks.
    public static let success = dynamic(0x1F8A3B, 0x32D74B)
    /// Field height: 22 pt on Mac, a touch target on iPad.
    #if os(macOS)
    public static let control: CGFloat = 22
    #else
    public static let control: CGFloat = 30
    #endif
    /// A form's label column.
    public static let labelWidth: CGFloat = 76
}

extension View {
    /// Liquid Glass on macOS 26 / iOS 26, the regular material before.
    public func paralaxGlass(in shape: some Shape) -> some View {
        Group {
            if #available(macOS 26, iOS 26, *) {
                glassEffect(.regular, in: shape)
            } else {
                background(.regularMaterial, in: shape)
            }
        }
    }
}
