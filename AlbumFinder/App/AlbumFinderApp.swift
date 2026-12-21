import SwiftUI

@main
struct AlbumFinderApp: App {
    // Один ViewModel і одне сховище «Улюблених» на весь застосунок.
    @StateObject private var viewModel = MusicViewModel()
    @StateObject private var favorites = FavoritesStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                .environmentObject(favorites)
        }
    }
}

/// Дві вкладки: пошук і «Улюблені».
struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                SearchView()
            }
            .tabItem { Label("Пошук", systemImage: "magnifyingglass") }

            NavigationStack {
                FavoritesView()
            }
            .tabItem { Label("Улюблені", systemImage: "heart") }
        }
    }
}
