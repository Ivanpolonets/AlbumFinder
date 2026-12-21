import Foundation

// MARK: - Допоміжні типи для «незручного» JSON від Last.fm
//
// Last.fm повертає дані не завжди однаково:
//  • список (наприклад, треки) може прийти масивом, а може — одним об'єктом,
//    якщо елемент лише один;
//  • числа іноді приходять рядком ("1500"), іноді числом (1500), іноді null;
//  • порожнє поле буває рядком "" замість об'єкта (наприклад, "tags": "").
// Ці обгортки дозволяють розібрати такий JSON і не «впасти» через одне поле.

/// Масив або один об'єкт → завжди масив.
struct OneOrMany<Element: Decodable>: Decodable {
    let items: [Element]

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let array = try? container.decode([Element].self) {
            items = array
        } else if let single = try? container.decode(Element.self) {
            items = [single]
        } else {
            items = []
        }
    }
}

/// Число, яке може прийти як Int, як String або як null.
struct FlexibleInt: Decodable, Hashable {
    let value: Int?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = nil
        } else if let number = try? container.decode(Int.self) {
            value = number
        } else if let text = try? container.decode(String.self) {
            value = Int(text)
        } else {
            value = nil
        }
    }
}

/// Поле, яке краще пропустити, ніж зламати розбір усієї відповіді.
struct Lossy<Wrapped: Decodable>: Decodable {
    let value: Wrapped?

    init(from decoder: Decoder) throws {
        value = try? decoder.singleValueContainer().decode(Wrapped.self)
    }
}

// MARK: - Зображення

/// Картинка Last.fm: посилання лежить під ключем "#text".
struct LastFMImage: Decodable, Hashable {
    let url: String
    let size: String?

    enum CodingKeys: String, CodingKey {
        case url = "#text"
        case size
    }
}

extension Array where Element == LastFMImage {
    /// Найбільша доступна картинка (для детального екрана).
    var bestURL: URL? {
        url(preferring: ["mega", "extralarge", "large", "medium", "small"])
    }

    /// Середня картинка (для мініатюр у списку).
    var thumbnailURL: URL? {
        url(preferring: ["large", "medium", "extralarge", "small"])
    }

    private func url(preferring sizes: [String]) -> URL? {
        for size in sizes {
            if let image = first(where: { $0.size == size && !$0.url.isEmpty }),
               let url = URL(string: image.url) {
                return url
            }
        }
        return nil
    }
}

// MARK: - artist.gettopalbums

struct TopAlbumsResponse: Decodable {
    let topalbums: TopAlbumsContainer
}

struct TopAlbumsContainer: Decodable {
    let album: OneOrMany<TopAlbum>?
}

struct TopAlbum: Decodable, Identifiable, Hashable {
    let name: String
    let playcount: FlexibleInt?
    let artist: ArtistReference
    let image: [LastFMImage]?

    var id: String { artist.name + "|" + name }

    /// Коротке посилання на альбом для навігації та «Улюблених».
    var reference: AlbumRef {
        AlbumRef(artist: artist.name, name: name, imageURL: image?.thumbnailURL)
    }
}

struct ArtistReference: Decodable, Hashable {
    let name: String
}

// MARK: - album.getinfo

struct AlbumInfoResponse: Decodable {
    let album: AlbumInfo
}

struct AlbumInfo: Decodable {
    let name: String
    let artist: String
    let image: [LastFMImage]?
    let listeners: FlexibleInt?
    let playcount: FlexibleInt?
    let tracks: Lossy<TracksContainer>?
    let tags: Lossy<TagsContainer>?
    let wiki: Lossy<Wiki>?
}

struct TracksContainer: Decodable {
    let track: OneOrMany<Track>?
}

struct Track: Decodable {
    let name: String
    let duration: FlexibleInt?
    let attributes: TrackAttributes?

    enum CodingKeys: String, CodingKey {
        case name, duration
        case attributes = "@attr"
    }
}

struct TrackAttributes: Decodable {
    let rank: FlexibleInt?
}

struct TagsContainer: Decodable {
    let tag: OneOrMany<Tag>?
}

struct Tag: Decodable {
    let name: String
}

struct Wiki: Decodable {
    let summary: String?
}

// MARK: - Помилка від Last.fm

/// Last.fm повідомляє про помилку так: {"error": 6, "message": "Artist not found"}
struct LastFMErrorResponse: Decodable {
    let error: Int
    let message: String
}

// MARK: - Моделі для інтерфейсу

/// Альбом, на який можна перейти або додати в «Улюблені».
/// Два альбоми однакові, якщо збігаються виконавець і назва.
struct AlbumRef: Codable, Hashable, Identifiable {
    let artist: String
    let name: String
    var imageURL: URL?

    var id: String { artist + "|" + name }

    static func == (lhs: AlbumRef, rhs: AlbumRef) -> Bool {
        lhs.artist == rhs.artist && lhs.name == rhs.name
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(artist)
        hasher.combine(name)
    }
}

/// Детальна інформація про альбом у зручному для екрана вигляді.
struct AlbumDetails {
    let name: String
    let artist: String
    let coverURL: URL?
    let listeners: Int?
    let playcount: Int?
    let tracks: [TrackItem]
    let tags: [String]
    let summary: String?
}

struct TrackItem: Identifiable, Equatable {
    let id: Int
    let number: Int
    let title: String
    let durationSeconds: Int?

    /// 215 секунд → "3:35"
    var durationText: String? {
        guard let seconds = durationSeconds else { return nil }
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

extension AlbumInfo {
    /// Перетворює «сиру» відповідь API на модель для екрана.
    func toDetails() -> AlbumDetails {
        let rawTracks = tracks?.value?.track?.items ?? []
        let trackItems = rawTracks.enumerated().map { index, track in
            TrackItem(
                id: index,
                number: track.attributes?.rank?.value ?? index + 1,
                title: track.name,
                durationSeconds: track.duration?.value.flatMap { $0 > 0 ? $0 : nil }
            )
        }

        let tagNames = (tags?.value?.tag?.items ?? []).map(\.name).prefix(5)

        return AlbumDetails(
            name: name,
            artist: artist,
            coverURL: image?.bestURL,
            listeners: listeners?.value,
            playcount: playcount?.value,
            tracks: trackItems,
            tags: Array(tagNames),
            summary: Self.cleanSummary(wiki?.value?.summary)
        )
    }

    /// Опис з Last.fm містить HTML і посилання «Read more on Last.fm» — прибираємо їх.
    static func cleanSummary(_ html: String?) -> String? {
        guard let html else { return nil }
        var text = html.replacingOccurrences(of: "<a[^>]*>.*?</a>", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        text = text
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
