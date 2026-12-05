import SwiftUI

/// Stacks rows top-down, each row `cells` subviews side by side in columns as wide as their widest shown cell (a one-line grid:
/// icon, name, value), and shows only the rows that fit whole, so a fixed-height bar never cuts a row at its edge. The width is
/// that of the shown rows. The last subview (a "Show all" control) appears only when some rows are left out or a cell
/// truncates; left-out views are placed outside the clipped bounds.
public struct FittingRows: Layout {
    var cells: Int
    var totalRows: Int?
    var fixedWidths: [CGFloat]?
    var spacing: CGFloat, gap: CGFloat
    /// A cell wider than this (a vertex list) truncates.
    public static let maxCell: CGFloat = 360

    /// `cells`: at least 1; `totalRows`: rows the caller left out of the subviews (Show all then shows); `fixedWidths`: bounded
    /// columns instead of measuring every text (frequent updates), ignored unless it has one width per cell; Show all then
    /// always shows, as the caller's rows are a live subset; `spacing` between rows, `gap` between columns.
    public init(cells: Int = 1, totalRows: Int? = nil, fixedWidths: [CGFloat]? = nil, spacing: CGFloat = 4, gap: CGFloat = 6) {
        self.cells = max(cells, 1); self.totalRows = totalRows; self.fixedWidths = fixedWidths?.count == self.cells ? fixedWidths : nil; self.spacing = spacing; self.gap = gap
    }

    /// Each subview's ideal size.
    public struct Cache {
        var ideal: [CGSize]
    }
    public func makeCache(subviews: Subviews) -> Cache {
        Cache(ideal: subviews.enumerated().map { i, view in
            let width = i < subviews.count - 1 ? fixedWidths?[i % cells] : nil
            return view.sizeThatFits(.init(width: width, height: nil))
        })
    }
    public func updateCache(_ cache: inout Cache, subviews: Subviews) { cache = makeCache(subviews: subviews) }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let plan = plan(subviews, proposal: proposal, cache: &cache)
        let width = max(plan.widths.reduce(0, +) + gap * CGFloat(cells - 1), plan.more ? (cache.ideal.last?.width ?? 0) : 0)
        if let height = proposal.height, height.isFinite { return CGSize(width: width, height: height) }
        return CGSize(width: width, height: plan.rows.prefix(plan.shown).map { ($0.map(\.height).max() ?? 0) + spacing }.reduce(0, +)
                      + (plan.more ? cache.ideal.last?.height ?? 0 : 0))
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        guard !subviews.isEmpty else { return }
        let plan = plan(subviews, proposal: .init(bounds.size), cache: &cache), hidden = CGPoint(x: bounds.minX, y: bounds.maxY + 10_000)
        var y = bounds.minY, index = 0
        for (r, row) in plan.rows.enumerated() {
            let height = row.map(\.height).max() ?? 0
            var x = bounds.minX
            for (c, size) in row.enumerated() {
                subviews[index].place(at: r < plan.shown ? CGPoint(x: x, y: y + (height - size.height) / 2) : hidden, proposal: .init(size))
                index += 1; x += plan.widths[c] + gap
            }
            if r < plan.shown { y += height + spacing }
        }
        subviews[subviews.count - 1].place(at: plan.more ? CGPoint(x: bounds.minX, y: y) : hidden, proposal: .unspecified)
    }

    /// Every cell's size by row, the column widths of the rows that fit whole in `height`, and whether "Show all" shows.
    private func plan(_ subviews: Subviews, proposal: ProposedViewSize, cache: inout Cache) -> (rows: [[CGSize]], widths: [CGFloat], shown: Int, more: Bool) {
        let limit = min(Self.maxCell, proposal.width ?? .infinity)
        var caps = Array(repeating: limit, count: cells)
        if fixedWidths == nil, cells >= 2, let width = proposal.width, width.isFinite {
            // Rows wider than a bounded column (a narrow bar): the name gets up to 40 % of the room, the value the rest; both truncate.
            let natural = (0..<cells).map { c in stride(from: c, to: subviews.count - 1, by: cells).map { cache.ideal[$0].width }.max() ?? 0 }
            let room = width - gap * CGFloat(cells - 1) - natural.dropLast(2).reduce(0, +)
            if natural.suffix(2).reduce(0, +) > room + 0.5 {
                let name = max(min(natural[cells - 2], max(room * 0.4, room - natural[cells - 1])), 0)
                caps[cells - 2] = name; caps[cells - 1] = max(room - name, 0)
            }
        }
        var truncated: [Bool] = []
        let sizes = subviews.dropLast().enumerated().map { i, cell in
            let ideal = cache.ideal[i], cap = caps[i % cells]
            if i % cells == 0 { truncated.append(false) }
            if ideal.width <= cap { return ideal }
            truncated[truncated.count - 1] = true
            return cell.sizeThatFits(.init(width: cap, height: nil))
        }
        let rows = stride(from: 0, to: sizes.count, by: cells).map { Array(sizes[$0..<min($0 + cells, sizes.count)]) }
        let (shown, more) = Self.fit(rows.map { $0.map(\.height).max() ?? 0 }, truncated: truncated,
                                     button: cache.ideal.last?.height ?? 0, in: proposal.height, spacing: spacing,
                                     more: fixedWidths != nil || (totalRows ?? rows.count) > rows.count)
        let widths = fixedWidths ?? (0..<cells).map { c in rows.prefix(shown).compactMap { c < $0.count ? $0[c].width : nil }.max() ?? 0 }
        return (rows, widths, shown, more)
    }

    /// How many rows of `heights` fit whole in `height`, leaving room for "Show all" (`button` high) when it shows: when rows are
    /// left out, a row is `truncated` (its full text is otherwise only in a tooltip, which touch has not), or `more` forces it.
    public static func fit(_ heights: [CGFloat], truncated: [Bool], button: CGFloat, in height: CGFloat?, spacing: CGFloat, more: Bool = false) -> (shown: Int, more: Bool) {
        guard let height, height.isFinite else { return (heights.count, more || truncated.contains(true)) }
        guard heights.reduce(0, +) + spacing * CGFloat(max(heights.count - 1, 0)) > height + 0.5 || truncated.contains(true) || more else { return (heights.count, false) }
        let limit = height - button - spacing + 0.5
        var y: CGFloat = 0, shown = 0
        for h in heights { if y + h > limit { break }; y += h + spacing; shown += 1 }
        return (shown, true)
    }
}
