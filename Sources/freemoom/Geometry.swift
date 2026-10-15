import AppKit

/// FreeMoom works in two coordinate spaces and the conversion between them is
/// the single most common source of bugs in a macOS window manager.
///
///   AppKit (NSScreen):  origin bottom-left of the primary display, y grows up
///   Accessibility (AX): origin top-left  of the primary display, y grows down
///
/// Every frame we hand to or read from AX goes through `toAX` / `toAppKit`.
enum Space {
    /// The primary display is the one whose AppKit frame contains (0, 0).
    static var primaryHeight: CGFloat {
        let primary = NSScreen.screens.first { $0.frame.origin == .zero } ?? NSScreen.screens[0]
        return primary.frame.height
    }

    static func toAX(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX, y: primaryHeight - r.maxY, width: r.width, height: r.height)
    }

    static func toAppKit(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX, y: primaryHeight - (r.minY + r.height), width: r.width, height: r.height)
    }
}

extension NSScreen {
    /// The usable area of a display: full frame minus the menu bar and the Dock.
    /// Snapping to `frame` instead of `visibleFrame` is what makes naive window
    /// managers shove windows under the Dock.
    var usableFrameAX: CGRect { Space.toAX(visibleFrame) }

    static func containing(_ axFrame: CGRect) -> NSScreen {
        let appKit = Space.toAppKit(axFrame)
        let center = CGPoint(x: appKit.midX, y: appKit.midY)
        return NSScreen.screens.first { $0.frame.contains(center) }
            ?? NSScreen.main
            ?? NSScreen.screens[0]
    }

    /// Displays left to right, so "next display" is predictable rather than
    /// dependent on however the system happens to order them.
    static var orderedLeftToRight: [NSScreen] {
        NSScreen.screens.sorted { $0.frame.minX < $1.frame.minX }
    }
}

struct Gaps {
    var outer: CGFloat = 0
    var inner: CGFloat = 0
}

enum Geometry {
    /// A cell span inside a cols x rows grid laid over `area`.
    /// `col` and `row` are zero-indexed from the top-left, matching AX space.
    static func gridCell(area: CGRect, cols: Int, rows: Int,
                         col: Int, row: Int, spanCols: Int = 1, spanRows: Int = 1,
                         gaps: Gaps = Gaps()) -> CGRect {
        let cols = max(1, cols), rows = max(1, rows)
        let field = area.insetBy(dx: gaps.outer, dy: gaps.outer)
        let cellW = field.width / CGFloat(cols)
        let cellH = field.height / CGFloat(rows)
        let col = min(max(0, col), cols - 1)
        let row = min(max(0, row), rows - 1)
        let spanCols = min(max(1, spanCols), cols - col)
        let spanRows = min(max(1, spanRows), rows - row)

        let half = gaps.inner / 2
        var r = CGRect(
            x: field.minX + cellW * CGFloat(col),
            y: field.minY + cellH * CGFloat(row),
            width: cellW * CGFloat(spanCols),
            height: cellH * CGFloat(spanRows)
        ).insetBy(dx: half, dy: half)

        // Inner gaps should not eat the outer edge, so give the border cells
        // their half-gap back on the sides that touch the field boundary.
        if col == 0 { r.origin.x -= half; r.size.width += half }
        if row == 0 { r.origin.y -= half; r.size.height += half }
        if col + spanCols == cols { r.size.width += half }
        if row + spanRows == rows { r.size.height += half }
        return r.integral
    }

    static func centered(in area: CGRect, ratio: CGFloat) -> CGRect {
        let ratio = min(max(0.1, ratio), 1.0)
        let w = area.width * ratio, h = area.height * ratio
        return CGRect(x: area.midX - w / 2, y: area.midY - h / 2, width: w, height: h).integral
    }

    /// Keep a frame inside its display. Shrink before shoving, so an oversized
    /// window ends up fully visible rather than hanging off one edge.
    static func clamp(_ r: CGRect, to area: CGRect) -> CGRect {
        var r = r
        r.size.width = min(r.width, area.width)
        r.size.height = min(r.height, area.height)
        r.origin.x = min(max(r.minX, area.minX), area.maxX - r.width)
        r.origin.y = min(max(r.minY, area.minY), area.maxY - r.height)
        return r.integral
    }

    /// Grow or shrink around the center by `delta` points on every side.
    static func resized(_ r: CGRect, by delta: CGFloat, in area: CGRect) -> CGRect {
        let grown = CGRect(x: r.minX - delta, y: r.minY - delta,
                           width: max(120, r.width + delta * 2),
                           height: max(80, r.height + delta * 2))
        return clamp(grown, to: area)
    }

    /// Carry a window to another display, keeping its position and size
    /// proportional to the usable area it came from.
    static func reproportioned(_ r: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
        guard source.width > 0, source.height > 0 else { return target }
        let fx = (r.minX - source.minX) / source.width
        let fy = (r.minY - source.minY) / source.height
        let fw = r.width / source.width
        let fh = r.height / source.height
        return clamp(CGRect(x: target.minX + fx * target.width,
                            y: target.minY + fy * target.height,
                            width: fw * target.width,
                            height: fh * target.height), to: target)
    }
}
