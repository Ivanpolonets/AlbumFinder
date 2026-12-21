import SwiftUI

/// Екран 2: детальна інформація про альбом — обкладинка, треки, опис.
struct AlbumDetailView: View {
    let album: AlbumRef

    @EnvironmentObject private var viewModel: MusicViewModel
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        content
            .navigationTitle(album.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        favorites.toggle(album)
                    } label: {
                        Image(systemName: favorites.isFavorite(album) ? "heart.fill" : "heart")
                            .foregroundStyle(.pink)
                    }
                    .accessibilityLabel(favorites.isFavorite(album) ? "Прибрати з улюблених" : "Додати в улюблені")
                }
            }
            .task(id: album) {
                await viewModel.loadDetails(for: album)
            }
            .alert(viewModel.alertMessage ?? "", isPresented: alertBinding) {
                Button("OK", role: .cancel) {}
            }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.detailAlbum != album {
            loadingView
        } else {
            switch viewModel.detailState {
            case .loading:
                loadingView
            case .failed(let message):
                ContentUnavailableView {
                    Label("Не вдалося завантажити альбом", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Спробувати ще раз") {
                        Task { await viewModel.loadDetails(for: album) }
                    }
                    .buttonStyle(.borderedProminent)
                }
            case .loaded(let details):
                detailList(details)
            }
        }
    }

    private var loadingView: some View {
        ProgressView("Завантаження альбому…")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func detailList(_ details: AlbumDetails) -> some View {
        List {
            // Заголовок з обкладинкою
            Section {
                VStack(spacing: 10) {
                    cover
                        .frame(width: 240, height: 240)
                        .shadow(radius: 6)
                    Text(details.name)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                    Text(details.artist)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 16) {
                        if let listeners = details.listeners {
                            Label(listeners.formatted(), systemImage: "person.2")
                        }
                        if let playcount = details.playcount {
                            Label(playcount.formatted(), systemImage: "play.circle")
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }

            // Кнопка збереження обкладинки у Фото
            Section {
                Button {
                    Task { await viewModel.saveCover() }
                } label: {
                    Label(viewModel.isSavingCover ? "Зберігаю…" : "Зберегти обкладинку у Фото",
                          systemImage: "square.and.arrow.down")
                }
                .disabled(viewModel.coverImage == nil || viewModel.isSavingCover)
            }

            if !details.tags.isEmpty {
                Section("Жанри") {
                    Text(details.tags.joined(separator: " · "))
                }
            }

            Section("Треки (\(details.tracks.count))") {
                if details.tracks.isEmpty {
                    Text("Last.fm не має списку треків для цього альбому.")
                        .foregroundStyle(.secondary)
                }
                ForEach(details.tracks) { track in
                    HStack {
                        Text("\(track.number).")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 30, alignment: .trailing)
                        Text(track.title)
                        Spacer()
                        if let duration = track.durationText {
                            Text(duration)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            if let summary = details.summary {
                Section("Про альбом") {
                    Text(summary).font(.callout)
                }
            }
        }
    }

    @ViewBuilder
    private var cover: some View {
        if let image = viewModel.coverImage {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            CoverThumbnail(url: nil)
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { viewModel.alertMessage != nil },
            set: { if !$0 { viewModel.alertMessage = nil } }
        )
    }
}
