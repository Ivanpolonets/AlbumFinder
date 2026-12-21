import SwiftUI

/// Екран 3: «Улюблені» альбоми, збережені на пристрої.
struct FavoritesView: View {
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        Group {
            if favorites.albums.isEmpty {
                ContentUnavailableView(
                    "Поки порожньо",
                    systemImage: "heart",
                    description: Text("Натисніть сердечко на сторінці альбому, щоб додати його сюди.")
                )
            } else {
                List {
                    ForEach(favorites.albums) { album in
                        NavigationLink(value: album) {
                            AlbumRow(album: album, subtitle: album.artist)
                        }
                    }
                    .onDelete { offsets in
                        favorites.remove(at: offsets)
                    }
                }
            }
        }
        .navigationTitle("Улюблені")
        .toolbar {
            if !favorites.albums.isEmpty {
                EditButton()
            }
        }
        .navigationDestination(for: AlbumRef.self) { album in
            AlbumDetailView(album: album)
        }
    }
}
