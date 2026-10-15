import AppKit
import ServiceManagement

/// The "FM" mark, drawn in code so there are no image assets to keep in sync.
/// The menu bar version is a template image, which means macOS tints it for
/// light and dark menu bars automatically.
enum Icon {
    static func menuBarImage(side: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: side + 4, height: side))
        image.lockFocus()
        let text = NSAttributedString(string: "FM", attributes: [
            .font: NSFont.systemFont(ofSize: side * 0.72, weight: .heavy),
            .foregroundColor: NSColor.black,
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: ((side + 4) - size.width) / 2,
                              y: (side - size.height) / 2))
        image.unlockFocus()
        image.isTemplate = true
        return image
    }

    /// The Finder / Dock icon: a rounded slate tile with the mark on it.
    static func appIconImage(side: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: side, height: side))
        image.lockFocus()
        let inset = side * 0.06
        let rect = NSRect(x: inset, y: inset, width: side - inset * 2, height: side - inset * 2)
        let tile = NSBezierPath(roundedRect: rect, xRadius: side * 0.22, yRadius: side * 0.22)

        NSGradient(starting: NSColor(calibratedRed: 0.17, green: 0.19, blue: 0.23, alpha: 1),
                   ending: NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.10, alpha: 1))?
            .draw(in: tile, angle: -90)

        // A hairline of the three slices this thing exists to make.
        NSColor(calibratedWhite: 1, alpha: 0.16).setStroke()
        let line = NSBezierPath()
        line.lineWidth = max(1, side * 0.012)
        for fraction in [1.0 / 3.0, 2.0 / 3.0] {
            let x = rect.minX + rect.width * fraction
            line.move(to: NSPoint(x: x, y: rect.minY + rect.height * 0.14))
            line.line(to: NSPoint(x: x, y: rect.maxY - rect.height * 0.14))
        }
        line.stroke()

        let text = NSAttributedString(string: "FM", attributes: [
            .font: NSFont.systemFont(ofSize: side * 0.38, weight: .heavy),
            .foregroundColor: NSColor.white,
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: (side - size.width) / 2, y: (side - size.height) / 2))
        image.unlockFocus()
        return image
    }

    /// Used by scripts/build-app.sh to produce the .icns inputs.
    static func writePNG(side: Int, to path: String) -> Bool {
        let image = appIconImage(side: CGFloat(side))
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { return false }
        return (try? png.write(to: URL(fileURLWithPath: path))) != nil
    }
}

/// Menu bar mode. The same binary serves the CLI; this runs when it is
/// launched from inside FreeMoom.app.
final class MenuBarApp: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let hotkeys = HotkeyDaemon()
    private var bound: [HotkeyDaemon.Binding] = []

    func run() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)   // menu bar only, no Dock tile
        app.delegate = self
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Permission.isMenuBarApp = true
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = Icon.menuBarImage()
        statusItem.button?.toolTip = "FreeMoom"

        let trusted = Permission.prompt()
        Log.write("FreeMoom started. accessibility trusted: \(trusted)")
        do {
            bound = try hotkeys.register(verbose: false)
            Log.write("bound \(bound.count) hotkey(s): " +
                      bound.map { describe($0) + " -> " + $0.command.joined(separator: " ") }
                           .joined(separator: ", "))
        } catch {
            bound = []
            Log.write("hotkey registration failed: \(error)")
        }
        buildMenu(trusted: trusted)
    }

    private func buildMenu(trusted: Bool) {
        let menu = NSMenu()

        if !trusted {
            let warning = NSMenuItem(title: "Accessibility permission needed", action: #selector(openAccessibilitySettings), keyEquivalent: "")
            warning.target = self
            menu.addItem(warning)
            menu.addItem(.separator())
        }

        // The window actions, labelled with whichever hotkey actually bound.
        for (title, command) in [("Snap Left", "third-left"),
                                 ("Snap Middle", "third-mid"),
                                 ("Snap Right", "third-right")] {
            let item = NSMenuItem(title: title, action: #selector(runCommand(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = [command, "--gap", "1"]
            if let binding = bound.first(where: { $0.command.first == command }) {
                item.title = "\(title)  (\(describe(binding)))"
            }
            menu.addItem(item)
        }

        menu.addItem(.separator())
        for (title, command) in [("Maximize", "max"), ("Center", "center"), ("Revert", "revert")] {
            let item = NSMenuItem(title: title, action: #selector(runCommand(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = command == "center" ? [command, "0.8"] : [command]
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let edit = NSMenuItem(title: "Edit Hotkeys...", action: #selector(editHotkeys), keyEquivalent: "")
        edit.target = self
        menu.addItem(edit)

        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit FreeMoom", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    private func describe(_ b: HotkeyDaemon.Binding) -> String {
        let symbols = ["ctrl": "\u{2303}", "control": "\u{2303}", "alt": "\u{2325}",
                       "opt": "\u{2325}", "option": "\u{2325}", "shift": "\u{21E7}",
                       "cmd": "\u{2318}", "command": "\u{2318}"]
        let mods = b.mods.compactMap { symbols[$0.lowercased()] }.joined()
        return mods + b.key.uppercased()
    }

    @objc private func runCommand(_ sender: NSMenuItem) {
        guard let argv = sender.representedObject as? [String] else { return }
        Log.write("menu: \(argv.joined(separator: " "))")
        Commands.run(argv)
    }

    @objc private func editHotkeys() {
        try? HotkeyDaemon.writeDefaultConfigIfMissing()
        NSWorkspace.shared.open(HotkeyDaemon.configURL)
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
                sender.state = .off
            } else {
                try SMAppService.mainApp.register()
                sender.state = .on
            }
        } catch {
            NSSound.beep()
        }
    }

    @objc private func quit() { NSApplication.shared.terminate(nil) }
}
