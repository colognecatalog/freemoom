import AppKit

let usage = """
freemoom - a free window manager for macOS

USAGE
  freemoom <command> [args] [--gap N] [--margin N]

HALVES AND QUARTERS
  left | right | top | bottom        snap to half the usable screen
  tl | tr | bl | br                  snap to a quarter
  third-left | third-mid | third-right
  two-thirds-left | two-thirds-right

GRID
  grid COLS ROWS COL ROW [SPANC SPANR]
                                     arbitrary cell span, zero-indexed from
                                     the top-left, for example:
                                     freemoom grid 3 2 1 0 2 1

SIZE AND POSITION
  max                                fill the usable screen
  center [RATIO]                     center at a fraction of the screen (0.8)
  grow [N] | shrink [N]              resize around the center, default 40
  move left|right|up|down [N]        nudge, default 40
  display next|prev                  send to another display, proportionally

OTHER
  revert                             restore the frame from before the last move
  info                               report the focused window and its display
  daemon                             register global hotkeys and stay running
  hotkeys                            print the hotkey config path
  version                            print the version

OPTIONS
  --gap N        gap between tiled windows, default 0
  --margin N     gap around the screen edge, default 0

Windows are moved through the documented Accessibility API, so FreeMoom needs
Accessibility permission. Some windows refuse to resize (Xcode simulators,
certain Electron dialogs); FreeMoom reports that rather than failing silently.
"""

enum Commands {
    static func run(_ argv: [String]) {
        var args = argv
        var gaps = Gaps()

        // Pull the options out wherever they appear.
        var i = 0
        while i < args.count {
            if args[i] == "--gap", i + 1 < args.count, let v = Double(args[i + 1]) {
                gaps.inner = CGFloat(v); args.removeSubrange(i...(i + 1)); continue
            }
            if args[i] == "--margin", i + 1 < args.count, let v = Double(args[i + 1]) {
                gaps.outer = CGFloat(v); args.removeSubrange(i...(i + 1)); continue
            }
            i += 1
        }

        guard let command = args.first else { print(usage); return }
        let rest = Array(args.dropFirst())
        let number = { (index: Int, fallback: CGFloat) -> CGFloat in
            index < rest.count ? CGFloat(Double(rest[index]) ?? Double(fallback)) : fallback
        }

        switch command {
        case "-h", "--help", "help": print(usage)
        case "-v", "--version", "version": print("freemoom \(freemoomVersion)")
        case "hotkeys": print(HotkeyDaemon.configURL.path)
        case "daemon":
            Permission.ensure()
            do { try HotkeyDaemon().run() }
            catch { fail("could not start the daemon: \(error.localizedDescription)") }
        case "info": info()
        case "_icon":
            guard rest.count >= 2, let side = Int(rest[0]) else {
                fail("usage: freemoom _icon SIDE PATH"); return
            }
            if !Icon.writePNG(side: side, to: rest[1]) { fail("could not write \(rest[1])") }
        case "revert": revert()

        case "left":   tile(gaps) { Geometry.gridCell(area: $0, cols: 2, rows: 1, col: 0, row: 0, gaps: gaps) }
        case "right":  tile(gaps) { Geometry.gridCell(area: $0, cols: 2, rows: 1, col: 1, row: 0, gaps: gaps) }
        case "top":    tile(gaps) { Geometry.gridCell(area: $0, cols: 1, rows: 2, col: 0, row: 0, gaps: gaps) }
        case "bottom": tile(gaps) { Geometry.gridCell(area: $0, cols: 1, rows: 2, col: 0, row: 1, gaps: gaps) }
        case "tl":     tile(gaps) { Geometry.gridCell(area: $0, cols: 2, rows: 2, col: 0, row: 0, gaps: gaps) }
        case "tr":     tile(gaps) { Geometry.gridCell(area: $0, cols: 2, rows: 2, col: 1, row: 0, gaps: gaps) }
        case "bl":     tile(gaps) { Geometry.gridCell(area: $0, cols: 2, rows: 2, col: 0, row: 1, gaps: gaps) }
        case "br":     tile(gaps) { Geometry.gridCell(area: $0, cols: 2, rows: 2, col: 1, row: 1, gaps: gaps) }
        case "third-left":  tile(gaps) { Geometry.gridCell(area: $0, cols: 3, rows: 1, col: 0, row: 0, gaps: gaps) }
        case "third-mid":   tile(gaps) { Geometry.gridCell(area: $0, cols: 3, rows: 1, col: 1, row: 0, gaps: gaps) }
        case "third-right": tile(gaps) { Geometry.gridCell(area: $0, cols: 3, rows: 1, col: 2, row: 0, gaps: gaps) }
        case "two-thirds-left":
            tile(gaps) { Geometry.gridCell(area: $0, cols: 3, rows: 1, col: 0, row: 0, spanCols: 2, gaps: gaps) }
        case "two-thirds-right":
            tile(gaps) { Geometry.gridCell(area: $0, cols: 3, rows: 1, col: 1, row: 0, spanCols: 2, gaps: gaps) }

        case "max":    tile(gaps) { $0.insetBy(dx: gaps.outer, dy: gaps.outer).integral }
        case "center": tile(gaps) { Geometry.centered(in: $0, ratio: number(0, 0.8)) }

        case "grid":
            guard rest.count >= 4, let cols = Int(rest[0]), let rows = Int(rest[1]),
                  let col = Int(rest[2]), let row = Int(rest[3]) else {
                fail("usage: freemoom grid COLS ROWS COL ROW [SPANC SPANR]"); return
            }
            let spanC = rest.count > 4 ? Int(rest[4]) ?? 1 : 1
            let spanR = rest.count > 5 ? Int(rest[5]) ?? 1 : 1
            tile(gaps) { Geometry.gridCell(area: $0, cols: cols, rows: rows, col: col, row: row,
                                          spanCols: spanC, spanRows: spanR, gaps: gaps) }

        case "grow":   reshape { Geometry.resized($0, by: number(0, 40), in: $1) }
        case "shrink": reshape { Geometry.resized($0, by: -number(0, 40), in: $1) }

        case "move":
            guard let dir = rest.first else { fail("usage: freemoom move left|right|up|down [N]"); return }
            let d = number(1, 40)
            // AX space grows downward, so "up" subtracts from y.
            let delta: CGPoint
            switch dir {
            case "left":  delta = CGPoint(x: -d, y: 0)
            case "right": delta = CGPoint(x: d, y: 0)
            case "up":    delta = CGPoint(x: 0, y: -d)
            case "down":  delta = CGPoint(x: 0, y: d)
            default: fail("unknown direction \"\(dir)\""); return
            }
            reshape { frame, area in
                Geometry.clamp(frame.offsetBy(dx: delta.x, dy: delta.y), to: area)
            }

        case "display":
            let forward = rest.first != "prev"
            sendToDisplay(forward: forward, gaps: gaps)

        default:
            fail("unknown command \"\(command)\". Run freemoom --help")
        }
    }

    // MARK: - plumbing

    private static func fail(_ message: String) {
        FileHandle.standardError.write("freemoom: \(message)\n".data(using: .utf8)!)
    }

    private static func withWindow(_ body: (AXWindow, CGRect, CGRect, NSScreen) -> Void) {
        Permission.ensure()
        guard let window = AXWindow.focused() else {
            fail("no focused window found"); return
        }
        guard let frame = window.frame else {
            fail("could not read the frame of \(window.appName)'s window"); return
        }
        let screen = NSScreen.containing(frame)
        body(window, frame, screen.usableFrameAX, screen)
    }

    /// Snap to a frame computed purely from the usable area.
    private static func tile(_ gaps: Gaps, _ compute: (CGRect) -> CGRect) {
        withWindow { window, frame, area, _ in
            guard window.isResizable else {
                fail("\(window.appName) will not let this window be resized"); return
            }
            Undo.remember(window.undoKey, frame)
            let target = Geometry.clamp(compute(area), to: area)
            if !window.setFrame(target) {
                fail("\(window.appName) did not accept the exact frame, it may have a minimum size")
            }
        }
    }

    /// Transform the current frame relative to its usable area.
    private static func reshape(_ compute: (CGRect, CGRect) -> CGRect) {
        withWindow { window, frame, area, _ in
            Undo.remember(window.undoKey, frame)
            _ = window.setFrame(compute(frame, area))
        }
    }

    private static func sendToDisplay(forward: Bool, gaps: Gaps) {
        withWindow { window, frame, area, screen in
            let screens = NSScreen.orderedLeftToRight
            guard screens.count > 1, let current = screens.firstIndex(of: screen) else {
                fail("only one display is connected"); return
            }
            let next = screens[(current + (forward ? 1 : screens.count - 1)) % screens.count]
            Undo.remember(window.undoKey, frame)
            let target = Geometry.reproportioned(frame, from: area, to: next.usableFrameAX)
            _ = window.setFrame(target)
        }
    }

    private static func revert() {
        withWindow { window, frame, _, _ in
            guard let previous = Undo.recall(window.undoKey) else {
                fail("nothing remembered for this window yet"); return
            }
            Undo.remember(window.undoKey, frame)   // so revert toggles
            _ = window.setFrame(previous)
        }
    }

    private static func info() {
        withWindow { window, frame, area, screen in
            let appKit = Space.toAppKit(frame)
            print("""
            app:        \(window.appName) (pid \(window.pid))
            title:      \(window.title.isEmpty ? "(none)" : window.title)
            resizable:  \(window.isResizable)
            frame (AX): x \(Int(frame.minX)) y \(Int(frame.minY)) w \(Int(frame.width)) h \(Int(frame.height))
            frame (NS): x \(Int(appKit.minX)) y \(Int(appKit.minY)) w \(Int(appKit.width)) h \(Int(appKit.height))
            display:    \(screen.localizedName)
            usable:     x \(Int(area.minX)) y \(Int(area.minY)) w \(Int(area.width)) h \(Int(area.height))
            displays:   \(NSScreen.orderedLeftToRight.map(\.localizedName).joined(separator: ", "))
            """)
        }
    }
}

// One binary, two personalities. Launched from inside FreeMoom.app with no
// arguments it becomes the menu bar app; anywhere else it is the CLI.
let argv = Array(CommandLine.arguments.dropFirst())
let launchedFromBundle = Bundle.main.bundleURL.pathExtension == "app"

if launchedFromBundle && argv.isEmpty {
    // Held in a top-level binding on purpose: NSApplication.delegate is weak,
    // so a temporary here would be deallocated and the status item would never
    // appear.
    let menuBar = MenuBarApp()
    menuBar.run()
} else {
    Commands.run(argv)
}
