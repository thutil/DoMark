import Foundation
import Observation

struct RecentItem: Codable, Identifiable, Hashable {
    let url: URL
    let isFolder: Bool
    /// Security-scoped bookmark. The app is sandboxed, so a plain URL from a past launch can't be
    /// read again — only this bookmark carries the user's permission across launches.
    /// Optional so lists saved before sandboxing still decode.
    var bookmark: Data?

    var id: URL { url }
    var name: String { url.lastPathComponent }
    var symbol: String { isFolder ? "folder" : "doc.text" }

    /// `~/Desktop/DoMark` rather than `/Users/someone/Desktop/DoMark`
    var displayPath: String {
        (url.deletingLastPathComponent().path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath
    }

    /// Menu titles are a single line, so two `README.md` from different projects can only be
    /// told apart by adding the folder they live in — and only when there really is a clash
    func menuTitle(among items: [RecentItem]) -> String {
        let clashes = items.contains { $0 != self && $0.name == name }
        return clashes ? "\(name) — \(url.deletingLastPathComponent().lastPathComponent)" : name
    }
}

/// Files and folders opened before, newest first, kept across launches.
/// Each entry keeps a security-scoped bookmark, which is what lets the sandboxed app open it again.
@MainActor
@Observable
final class RecentItems {
    static let key = "recentItems"
    static let limit = 10

    private(set) var items: [RecentItem]

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        items = defaults.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode([RecentItem].self, from: $0) } ?? []
    }

    func note(_ url: URL, isFolder: Bool) {
        // Standardized so `/a/../b.md` and `/b.md` count as one entry
        let standardized = url.standardizedFileURL
        let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
        let item = RecentItem(url: standardized, isFolder: isFolder, bookmark: bookmark)
        var updated = items.filter { $0.url != item.url }
        updated.insert(item, at: 0)
        set(Array(updated.prefix(Self.limit)))
    }

    /// Turns the bookmark back into a URL the sandbox lets us read, and keeps that access for the
    /// rest of the launch (at most `limit` items, so there is nothing worth giving back).
    /// Nil when the item is gone or its bookmark no longer resolves.
    func access(_ item: RecentItem) -> URL? {
        // Saved before sandboxing — the plain URL still works in an unsandboxed dev build
        guard let bookmark = item.bookmark else { return item.url }
        var isStale = false
        guard let url = try? URL(resolvingBookmarkData: bookmark, options: .withSecurityScope,
                                 relativeTo: nil, bookmarkDataIsStale: &isStale) else { return nil }
        guard url.startAccessingSecurityScopedResource() else { return nil }
        if isStale { note(url, isFolder: item.isFolder) } // moved or renamed — remember where it is now
        return url
    }

    func remove(_ item: RecentItem) {
        set(items.filter { $0.url != item.url })
    }

    func clear() {
        set([])
    }

    private func set(_ updated: [RecentItem]) {
        // Reopening the newest item changes nothing — don't redraw the menu for it
        guard updated != items else { return }
        items = updated
        defaults.set(try? JSONEncoder().encode(updated), forKey: Self.key)
    }
}
