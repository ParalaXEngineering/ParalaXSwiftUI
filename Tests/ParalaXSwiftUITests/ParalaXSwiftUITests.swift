import SwiftUI
import Testing
@testable import ParalaXSwiftUI

@Suite struct ModalLayoutTests {
    @Test func fractionOfWindowClampedToMax() {
        // 85 % of 1440 = 1224, capped by the form's 720; 88 % of 900 = 792.
        #expect(ModalLayout.form.size(in: CGSize(width: 1440, height: 900)) == CGSize(width: 720, height: 792))
        #expect(ModalLayout.wide.size(in: CGSize(width: 1000, height: 1000)) == CGSize(width: 850, height: 880))
    }

    @Test func minimumThenWindowWin() {
        // 85 % of 400 = 340 < min 360; a window smaller than the minimum caps it.
        #expect(ModalLayout.form.size(in: CGSize(width: 400, height: 600)).width == 360)
        #expect(ModalLayout.form.size(in: CGSize(width: 300, height: 400)) == CGSize(width: 300, height: 400))
    }
}

@Suite struct FittingRowsTests {
    @Test func allRowsFit() {
        #expect(FittingRows.fit([20, 20], truncated: [false, false], button: 16, in: 100, spacing: 4) == (2, false))
        #expect(FittingRows.fit([20, 20], truncated: [false, false], button: 16, in: nil, spacing: 4) == (2, false))
    }

    @Test func overflowLeavesRoomForShowAll() {
        // 4 x 20 + 3 x 4 = 92 > 60; limit 60 - 16 - 4 + 0.5 = 40.5: the first row fits, the second (24 + 20) does not.
        #expect(FittingRows.fit([20, 20, 20, 20], truncated: [false, false, false, false], button: 16, in: 60, spacing: 4) == (1, true))
        #expect(FittingRows.fit([10, 10, 10, 10], truncated: [false, false, false, false], button: 16, in: 50, spacing: 4) == (2, true))
    }

    @Test func unboundedHeightStillShowsTruncation() {
        #expect(FittingRows.fit([20], truncated: [true], button: 16, in: nil, spacing: 4) == (1, true))
        #expect(FittingRows.fit([20], truncated: [true], button: 16, in: .infinity, spacing: 4) == (1, true))
        #expect(FittingRows.fit([20], truncated: [false], button: 16, in: .infinity, spacing: 4, more: true) == (1, true))
    }

    @Test func degenerateInputsClamp() {
        #expect(FittingRows(cells: 0).cells == 1)
        #expect(FittingRows(cells: 2, fixedWidths: [10]).fixedWidths == nil)
        #expect(FittingRows(cells: 2, fixedWidths: [10, 20]).fixedWidths == [10, 20])
    }

    @Test func truncationOrMoreShowsTheButton() {
        #expect(FittingRows.fit([20], truncated: [true], button: 16, in: 100, spacing: 4) == (1, true))
        #expect(FittingRows.fit([20], truncated: [false], button: 16, in: 100, spacing: 4, more: true) == (1, true))
    }
}

@MainActor @Suite struct ParalaXActionTests {
    @Test func helpAndReasonOnlyWhileDisabled() {
        let on = ParalaXAction(id: "a", title: "Align", disabledReason: "Select two objects")
        #expect(on.help == "Align" && on.activeReason == nil)
        let off = ParalaXAction(id: "a", title: "Align", isEnabled: false, disabledReason: "Select two objects")
        #expect(off.help == "Align: Select two objects" && off.activeReason == "Select two objects")
        #expect(ParalaXAction(id: "a", title: "Align", isEnabled: false).help == "Align")
        #expect(ParalaXAction(id: "a", title: "Align", label: "Al").label == "Al")
    }

    @Test func menuOpensWhenSomethingIsReadable() {
        let dead = ParalaXAction(id: "x", title: "X", isEnabled: false)
        #expect(!ParalaXAction(id: "m", title: "M", subItems: [dead]).isMenuOpenable)
        #expect(ParalaXAction(id: "m", title: "M", subItems: [dead, ParalaXAction(id: "y", title: "Y")]).isMenuOpenable)
        #expect(ParalaXAction(id: "m", title: "M", subItems: [ParalaXAction(id: "z", title: "Z", isEnabled: false, disabledReason: "Why")]).isMenuOpenable)
        #expect(ParalaXAction(id: "m", title: "M", subItems: [ParalaXAction(id: "s", title: "S", isEnabled: false, subItems: [])]).isMenuOpenable)
        #expect(!ParalaXAction(id: "p", title: "P").isMenuOpenable)
        #expect(!ParalaXAction(id: "m", title: "M", isEnabled: false, subItems: [ParalaXAction(id: "y", title: "Y")]).isMenuOpenable)
    }

    @Test func clusterOverflowEndsInMore() {
        let actions = (1...7).map { ParalaXAction(id: "\($0)", title: "\($0)") }
        #expect(CommandCluster.layout(Array(actions.prefix(6)), columns: 3).map(\.action.id) == ["1", "2", "3", "4", "5", "6"])
        let shown = CommandCluster.layout(actions, columns: 3)
        #expect(shown.map(\.action.id) == ["1", "2", "3", "4", "5", "more"])
        #expect(shown.last?.action.subItems?.map(\.id) == ["6", "7"])
        #expect(CommandCluster.layout(actions, columns: 1).map(\.action.id) == ["1", "more"])
    }

    @Test func moreCellIdentityNeverCollides() {
        let actions = ["more", "b", "c"].map { ParalaXAction(id: $0, title: $0) }
        let ids = CommandCluster.layout(actions, columns: 1).map(\.id)
        #expect(ids.count == Set(ids).count)
        #expect(ids.last == "more:more")
    }

    /// The README's call shape compiles (trailing closures skip the defaulted `trailing`).
    @Test func modalShellCallShape() {
        _ = ModalShell(systemImage: "gear", subtitle: "3 fields") { Text("Title") } content: { Text("Body") } footer: { ModalKeyHint("Esc", "Cancel") }
    }

    @Test func nonPositiveColumnsClampToOne() {
        #expect(CommandCluster([], columns: 0).columns == 1)
        #expect(CommandCluster([], columns: -3).columns == 1)
        #expect(CommandCluster.width(columns: 0) == CommandCluster.width(columns: 1))
    }

    @Test func columnsByWidth() {
        let three = CommandCluster.width(columns: 3), two = CommandCluster.width(columns: 2)
        #expect(CommandCluster.columns(fitting: three) == 3)
        #expect(CommandCluster.columns(fitting: three - 1) == 2)
        #expect(CommandCluster.columns(fitting: two - 1) == 1)
    }
}

@Suite struct ContrastTests {
    /// WCAG relative luminance of 0xRRGGBB.
    private func luminance(_ v: UInt32) -> Double {
        func lin(_ c: UInt32) -> Double { let s = Double(c) / 255; return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(v >> 16 & 0xFF) + 0.7152 * lin(v >> 8 & 0xFF) + 0.0722 * lin(v & 0xFF)
    }

    @Test func whiteOnAccentFillIsReadable() {
        for fill: UInt32 in [0x1F6FE5, 0x0A63D6] { #expect(1.05 / (luminance(fill) + 0.05) >= 4.5) }
    }
}
