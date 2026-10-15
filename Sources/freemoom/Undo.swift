import Foundation

/// Remembers the frame a window had before FreeMoom last touched it, so a
/// move is always reversible. Moom calls this concept the original frame;
/// this is an independent implementation of the same idea.
enum Undo {
    private static var storeURL: URL {
        let dir = FileManager.default
            .homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/FreeMoom", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("undo.json")
    }

    private struct Entry: Codable {
        var x: Double, y: Double, w: Double, h: Double
        var at: Double
    }

    private static func load() -> [String: Entry] {
        guard let data = try? Data(contentsOf: storeURL),
              let map = try? JSONDecoder().decode([String: Entry].self, from: data) else { return [:] }
        return map
    }

    private static func save(_ map: [String: Entry]) {
        // Keep the store small: drop anything older than a day.
        let cutoff = Date().timeIntervalSince1970 - 86_400
        let trimmed = map.filter { $0.value.at > cutoff }
        if let data = try? JSONEncoder().encode(trimmed) {
            try? data.write(to: storeURL, options: .atomic)
        }
    }

    static func remember(_ key: String, _ frame: CGRect) {
        var map = load()
        map[key] = Entry(x: frame.minX, y: frame.minY, w: frame.width, h: frame.height,
                         at: Date().timeIntervalSince1970)
        save(map)
    }

    static func recall(_ key: String) -> CGRect? {
        guard let e = load()[key] else { return nil }
        return CGRect(x: e.x, y: e.y, width: e.w, height: e.h)
    }
}
