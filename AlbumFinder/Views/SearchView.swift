import SwiftUI

/// Екран 1: пошук виконавця і список його альбомів.
struct SearchView: View {
    @EnvironmentObject private var viewModel: MusicViewModel

    var body: some View {
        content
            .navigationTitle("Пошук альбомів")
            .searchable(text: $viewModel.query, prompt: "Виконавець, напр. Radiohead")
            .onSubmit(of: .search) { viewModel.search() }
            .navigationDestination(for: AlbumRef.self) { album in
                AlbumDetailView(album: album)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.searchState {
        case .idle:
            ContentUnavailableView(
                "Знайдіть виконавця",
                systemImage: "music.mic",
                description: Text("Введіть ім'я виконавця в рядку пошуку, щоб побачити його альбоми.")
            )

        case .loading:
            ProgressView("Шукаю альбоми…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .empty:
            ContentUnavailableView.search(text: viewModel.query)

        case .failed(let message):
            ContentUnavailableView {
                Label("Не вдалося завантажити", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Спробувати ще раз") { viewModel.search() }
                    .buttonStyle(.borderedProminent)
            }

        case .loaded(let albums):
            List {
                Section("Альбоми: \(viewModel.searchedArtist)") {
                    ForEach(albums) { album in
                        NavigationLink(value: album.reference) {
                            AlbumRow(album: album.reference, subtitle: playcountText(album))
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }

    private func playcountText(_ album: TopAlbum) -> String? {
        guard let count = album.playcount?.value else { return nil }
        return "Прослуховувань: \(count.formatted())"
    }
}

// MARK: - Спільні елементи списку

struct AlbumRow: View {
    let album: AlbumRef
    let subtitle: String?

    var body: some View {
        HStack(spacing: 12) {
            CoverThumbnail(url: album.imageURL)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text(album.name)
                    .font(.headline)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

/// Мініатюра обкладинки: AsyncImage вантажить картинку у фоні сам.
struct CoverThumbnail: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            default:
                placeholder
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.secondary.opacity(0.15))
            Image(systemName: "music.note")
                .foregroundStyle(.secondary)
        }
    }
}
