import SwiftUI

/// ViewModel у схемі MVVM: відповідає за пошук альбомів виконавця
/// і за отримання детальної інформації про альбом.
/// Екрани (View) лише показують його стан і передають дії користувача.
@MainActor
final class MusicViewModel: ObservableObject {

    enum SearchState {
        case idle
        case loading
        case loaded([TopAlbum])
        case empty
        case failed(String)
    }

    enum DetailState {
        case loading
        case loaded(AlbumDetails)
        case failed(String)
    }

    // MARK: Стан для екрана пошуку
    @Published var query = ""
    @Published private(set) var searchState: SearchState = .idle
    @Published private(set) var searchedArtist = ""

    // MARK: Стан для детального екрана
    @Published private(set) var detailAlbum: AlbumRef?
    @Published private(set) var detailState: DetailState = .loading
    @Published private(set) var coverImage: UIImage?
    @Published private(set) var isSavingCover = false
    @Published var alertMessage: String?

    private let service: MusicServiceProtocol
    private var searchTask: Task<Void, Never>?

    init(service: MusicServiceProtocol = LastFMService()) {
        self.service = service
    }

    // MARK: Пошук

    func search() {
        let artist = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !artist.isEmpty else { return }

        // Якщо попередній пошук ще триває — скасовуємо його.
        searchTask?.cancel()
        searchState = .loading

        searchTask = Task {
            do {
                let albums = try await service.topAlbums(artist: artist)
                guard !Task.isCancelled else { return }
                // Last.fm виправляє помилки в імені (autocorrect), тому беремо ім'я з відповіді.
                searchedArtist = albums.first?.artist.name ?? artist
                searchState = albums.isEmpty ? .empty : .loaded(albums)
            } catch is CancellationError {
                // Пошук замінено новим — нічого не показуємо.
            } catch {
                searchState = .failed(error.localizedDescription)
            }
        }
    }

    // MARK: Деталі альбому

    func loadDetails(for album: AlbumRef) async {
        detailAlbum = album
        detailState = .loading
        coverImage = nil

        do {
            let details = try await service.albumInfo(artist: album.artist, album: album.name)
            guard detailAlbum == album else { return }
            detailState = .loaded(details)

            // Обкладинку вантажимо окремо, у фоні: список треків уже видно.
            if let url = details.coverURL ?? album.imageURL,
               let data = try? await service.imageData(from: url),
               detailAlbum == album {
                coverImage = UIImage(data: data)
            }
        } catch is CancellationError {
            // Користувач пішов з екрана — нічого не робимо.
        } catch {
            if detailAlbum == album {
                detailState = .failed(error.localizedDescription)
            }
        }
    }

    // MARK: Збереження обкладинки у Фото

    func saveCover() async {
        guard let image = coverImage else {
            alertMessage = "Обкладинка ще не завантажилась."
            return
        }
        isSavingCover = true
        defer { isSavingCover = false }

        do {
            try await PhotoSaver.save(image)
            alertMessage = "Обкладинку збережено у Фото."
        } catch {
            alertMessage = error.localizedDescription
        }
    }
}
