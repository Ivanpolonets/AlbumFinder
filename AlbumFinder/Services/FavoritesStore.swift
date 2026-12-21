import SwiftUI

/// «Улюблені» альбоми: зберігаються на пристрої (UserDefaults у форматі JSON)
/// і не зникають після перезапуску застосунку.
@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var albums: [AlbumRef] = []

    private let defaults: UserDefaults
    private let storageKey = "favoriteAlbums"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func isFavorite(_ album: AlbumRef) -> Bool {
        albums.contains(album)
    }

    func toggle(_ album: AlbumRef) {
        if let index = albums.firstIndex(of: album) {
            albums.remove(at: index)
        } else {
            albums.insert(album, at: 0)
        }
        save()
    }

    func remove(at offsets: IndexSet) {
        albums.remove(atOffsets: offsets)
        save()
    }

    // MARK: Збереження

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let saved = try? JSONDecoder().decode([AlbumRef].self, from: data) else { return }
        albums = saved
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(albums) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
