import AppKit
import ApplicationServices

/// A window belonging to some other application, addressed through the
/// Accessibility API. This is the only supported way to move another app's
/// windows; everything here is documented API, no private CoreGraphics calls.
struct AXWindow {
    let element: AXUIElement
    let pid: pid_t
    let appName: String
    let title: String

    static func focused() -> AXWindow? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &value) == .success,
              let element = value as! AXUIElement? else { return nil }
        return AXWindow(element: element,
                        pid: app.processIdentifier,
                        appName: app.localizedName ?? "unknown",
                        title: Self.string(element, kAXTitleAttribute) ?? "")
    }

    private static func string(_ e: AXUIElement, _ attr: String) -> String? {
        var v: CFTypeRef?
        guard AXUIElementCopyAttributeValue(e, attr as CFString, &v) == .success else { return nil }
        return v as? String
    }

    /// Keys the undo entry. The window number from CGWindowListCopyWindowInfo
    /// is stable for the window's lifetime, unlike the title, which many apps
    /// rewrite constantly (a terminal with a spinner in its title defeats any
    /// title-based key). Window bounds and numbers are readable without the
    /// Screen Recording permission; only window titles require it.
    ///
    /// The AX frame and the CoreGraphics bounds are both in top-left global
    /// space, so they can be compared directly.
    var undoKey: String {
        if let number = windowNumber { return "\(pid):win\(number)" }
        return "\(pid):\(title)"
    }

    private var windowNumber: Int? {
        guard let frame = frame,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                  as? [[String: Any]] else { return nil }
        var best: (number: Int, distance: CGFloat)?
        for entry in list {
            guard let owner = entry[kCGWindowOwnerPID as String] as? pid_t, owner == pid,
                  let layer = entry[kCGWindowLayer as String] as? Int, layer == 0,
                  let number = entry[kCGWindowNumber as String] as? Int,
                  let boundsDict = entry[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: boundsDict as CFDictionary)
            else { continue }
            let distance = hypot(bounds.minX - frame.minX, bounds.minY - frame.minY)
                + hypot(bounds.width - frame.width, bounds.height - frame.height)
            if best == nil || distance < best!.distance { best = (number, distance) }
        }
        // A match should be nearly exact; anything far off is a different window.
        guard let best = best, best.distance < 8 else { return nil }
        return best.number
    }

    /// Frame in AX space (top-left origin).
    var frame: CGRect? {
        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef) == .success
        else { return nil }
        var origin = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(posRef as! AXValue, .cgPoint, &origin)
        AXValueGetValue(sizeRef as! AXValue, .cgSize, &size)
        return CGRect(origin: origin, size: size)
    }

    var isResizable: Bool {
        var settable = DarwinBoolean(false)
        AXUIElementIsAttributeSettable(element, kAXSizeAttribute as CFString, &settable)
        return settable.boolValue
    }

    /// Apply a frame in AX space.
    ///
    /// The size-position-size sequence is deliberate. Many apps clamp a
    /// requested size against the display the window currently sits on, so
    /// moving across displays fails unless you set size, then move, then set
    /// size again now that the window is on the target display.
    @discardableResult
    func setFrame(_ target: CGRect) -> Bool {
        AXUIElementSetMessagingTimeout(element, 1.0)
        var size = target.size
        var origin = target.origin
        if let v = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, v)
        }
        if let v = AXValueCreate(.cgPoint, &origin) {
            AXUIElementSetAttributeValue(element, kAXPositionAttribute as CFString, v)
        }
        if let v = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(element, kAXSizeAttribute as CFString, v)
        }
        guard let got = frame else { return false }
        // Apps with size increments or minimum sizes land close, not exact.
        return abs(got.minX - target.minX) < 12 && abs(got.minY - target.minY) < 12
    }
}

enum Permission {
    /// The CLI may exit on a missing permission; the menu bar app must not,
    /// or the first hotkey press before the user grants access would silently
    /// terminate the agent.
    static var isMenuBarApp = false

    /// Non-fatal check for the menu bar app: prompt once, report the state,
    /// and let the app keep running so the user can grant it and retry.
    @discardableResult
    static func prompt() -> Bool {
        if AXIsProcessTrusted() { return true }
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue()
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    /// Fatal check for the CLI, advisory in the app.
    static func ensure() {
        if AXIsProcessTrusted() { return }
        _ = prompt()
        if isMenuBarApp {
            NSSound.beep()
            return
        }
        FileHandle.standardError.write("""
        freemoom needs Accessibility permission to move other apps' windows.

        Grant it in System Settings > Privacy & Security > Accessibility.
        When running from a terminal, the permission belongs to the terminal
        application (Ghostty, iTerm, Terminal), not to freemoom itself.

        """.data(using: .utf8)!)
        exit(1)
    }
}
