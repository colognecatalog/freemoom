import AppKit
import Carbon.HIToolbox

/// Global hotkeys through Carbon's RegisterEventHotKey. It is old API but it
/// is still the documented, non-privileged way to claim a system-wide key
/// combination, and unlike a CGEvent tap it needs no extra permission.
final class HotkeyDaemon {
    struct Binding: Codable {
        var key: String
        var mods: [String]
        var command: [String]
    }

    private var commands: [UInt32: [String]] = [:]
    private var refs: [EventHotKeyRef?] = []
    private static var shared: HotkeyDaemon?

    static var configURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/freemoom/hotkeys.json")
    }

    private static let keyCodes: [String: UInt32] = [
        "a": 0, "b": 11, "c": 8, "d": 2, "e": 14, "f": 3, "g": 5, "h": 4,
        "i": 34, "j": 38, "k": 40, "l": 37, "m": 46, "n": 45, "o": 31, "p": 35,
        "q": 12, "r": 15, "s": 1, "t": 17, "u": 32, "v": 9, "w": 13, "x": 7,
        "y": 16, "z": 6,
        "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26, "8": 28,
        "9": 25, "0": 29,
        "left": 123, "right": 124, "down": 125, "up": 126,
        "return": 36, "space": 49, "escape": 53, "tab": 48,
        "pad1": 83, "pad2": 84, "pad3": 85, "pad4": 86, "pad5": 87,
        "pad6": 88, "pad7": 89, "pad8": 91, "pad9": 92, "pad0": 82,
    ]

    private static func modifierMask(_ names: [String]) -> UInt32 {
        var mask: UInt32 = 0
        for n in names {
            switch n.lowercased() {
            case "cmd", "command": mask |= UInt32(cmdKey)
            case "ctrl", "control": mask |= UInt32(controlKey)
            case "alt", "opt", "option": mask |= UInt32(optionKey)
            case "shift": mask |= UInt32(shiftKey)
            default: FileHandle.standardError.write("freemoom: unknown modifier \(n)\n".data(using: .utf8)!)
            }
        }
        return mask
    }

    static func writeDefaultConfigIfMissing() throws {
        let url = configURL
        if FileManager.default.fileExists(atPath: url.path) { return }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        let defaults: [Binding] = [
            .init(key: "left",  mods: ["ctrl", "alt"], command: ["left"]),
            .init(key: "right", mods: ["ctrl", "alt"], command: ["right"]),
            .init(key: "up",    mods: ["ctrl", "alt"], command: ["max"]),
            .init(key: "down",  mods: ["ctrl", "alt"], command: ["center", "0.8"]),
            .init(key: "pad7",  mods: ["ctrl", "alt"], command: ["tl"]),
            .init(key: "pad9",  mods: ["ctrl", "alt"], command: ["tr"]),
            .init(key: "pad1",  mods: ["ctrl", "alt"], command: ["bl"]),
            .init(key: "pad3",  mods: ["ctrl", "alt"], command: ["br"]),
            .init(key: "n",     mods: ["ctrl", "alt"], command: ["display", "next"]),
            .init(key: "z",     mods: ["ctrl", "alt"], command: ["revert"]),
        ]
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(defaults).write(to: url, options: .atomic)
    }

    /// Claim the configured key combinations. Returns the bindings that stuck.
    /// Does not start a run loop: the caller owns that, so the same code serves
    /// `freemoom daemon` and the menu bar app.
    @discardableResult
    func register(verbose: Bool = true) throws -> [Binding] {
        try Self.writeDefaultConfigIfMissing()
        let data = try Data(contentsOf: Self.configURL)
        let bindings = try JSONDecoder().decode([Binding].self, from: data)
        var bound: [Binding] = []

        Self.shared = self
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, _ -> OSStatus in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            guard status == noErr, let argv = HotkeyDaemon.shared?.commands[hotKeyID.id] else {
                return OSStatus(eventNotHandledErr)
            }
            Log.write("hotkey \(hotKeyID.id) fired: \(argv.joined(separator: " "))")
            Commands.run(argv)
            return noErr
        }, 1, &spec, nil, nil)

        for (i, b) in bindings.enumerated() {
            guard let code = Self.keyCodes[b.key.lowercased()] else {
                FileHandle.standardError.write("freemoom: unknown key \"\(b.key)\"\n".data(using: .utf8)!)
                continue
            }
            let id = EventHotKeyID(signature: OSType(0x464D4F4D), id: UInt32(i))
            var ref: EventHotKeyRef?
            let status = RegisterEventHotKey(code, Self.modifierMask(b.mods), id,
                                             GetEventDispatcherTarget(), 0, &ref)
            if status == noErr {
                commands[UInt32(i)] = b.command
                refs.append(ref)
                bound.append(b)
                if verbose {
                    print("bound \(b.mods.joined(separator: "+"))+\(b.key) -> \(b.command.joined(separator: " "))")
                }
            } else {
                Log.write("could not bind \(b.mods.joined(separator: "+"))+\(b.key), status \(status)")
                FileHandle.standardError.write(
                    "freemoom: could not bind \(b.mods.joined(separator: "+"))+\(b.key), another app owns it (status \(status))\n"
                        .data(using: .utf8)!)
            }
        }

        return bound
    }

    /// Headless daemon: claim the keys and sit on a run loop.
    func run() throws {
        // Unbuffered, so the bindings are reported immediately even when the
        // output is piped or redirected to a log.
        setvbuf(stdout, nil, _IONBF, 0)
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        try register()
        print("freemoom daemon running. Config: \(Self.configURL.path)")
        app.run()
    }
}
