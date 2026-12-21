import Foundation

// MARK: - Помилки, зрозумілі користувачу

enum MusicAPIError: LocalizedError, Equatable {
    case missingAPIKey
    case noConnection
    case notFound
    case invalidAPIKey
    case rateLimited
    case serviceUnavailable
    case server(String)
    case decoding

    /// Коди помилок Last.fm: https://www.last.fm/api/errorcodes
    init(lastFMCode: Int, message: String) {
        switch lastFMCode {
        case 6: self = .notFound
        case 10, 26: self = .invalidAPIKey
        case 29: self = .rateLimited
        case 11, 16: self = .serviceUnavailable
        default: self = .server(message)
        }
    }

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Не задано ключ Last.fm API. Додайте його в секрети збірки (LASTFM_API_KEY)."
        case .noConnection:
            return "Немає з'єднання з інтернетом. Перевірте мережу і спробуйте ще раз."
        case .notFound:
            return "Нічого не знайдено. Перевірте написання імені виконавця."
        case .invalidAPIKey:
            return "Ключ Last.fm API недійсний."
        case .rateLimited:
            return "Забагато запитів до Last.fm. Зачекайте хвилину і спробуйте ще раз."
        case .serviceUnavailable:
            return "Сервіс Last.fm тимчасово недоступний."
        case .server(let message):
            return "Помилка сервера: \(message)"
        case .decoding:
            return "Не вдалося обробити відповідь сервера."
        }
    }
}

// MARK: - Протокол сервісу (дозволяє підмінити мережу в тестах)

protocol MusicServiceProtocol {
    func topAlbums(artist: String) async throws -> [TopAlbum]
    func albumInfo(artist: String, album: String) async throws -> AlbumDetails
    func imageData(from url: URL) async throws -> Data
}

// MARK: - Конфігурація

enum AppConfig {
    /// Ключ підставляється під час збірки з налаштування LASTFM_API_KEY
    /// (див. project.yml та .github/workflows/build.yml), тому його немає в коді.
    static var lastFMAPIKey: String {
        let key = (Bundle.main.object(forInfoDictionaryKey: "LastFMAPIKey") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return key.hasPrefix("$(") ? "" : key
    }
}

// MARK: - Робота з Last.fm API

final class LastFMService: MusicServiceProtocol {
    private let apiKey: String
    private let session: URLSession
    private let baseURL = URL(string: "https://ws.audioscrobbler.com/2.0/")!
    private let decoder = JSONDecoder()

    init(apiKey: String = AppConfig.lastFMAPIKey, session: URLSession = .shared) {
        self.apiKey = apiKey
        self.session = session
    }

    /// Альбоми виконавця (метод artist.gettopalbums).
    func topAlbums(artist: String) async throws -> [TopAlbum] {
        let response: TopAlbumsResponse = try await request(
            method: "artist.gettopalbums",
            parameters: ["artist": artist, "limit": "30", "autocorrect": "1"]
        )
        // Last.fm іноді повертає «зламані» записи з назвою "(null)" — відкидаємо їх.
        return (response.topalbums.album?.items ?? [])
            .filter { !$0.name.isEmpty && $0.name != "(null)" }
    }

    /// Детальна інформація про альбом (метод album.getinfo).
    func albumInfo(artist: String, album: String) async throws -> AlbumDetails {
        let response: AlbumInfoResponse = try await request(
            method: "album.getinfo",
            parameters: ["artist": artist, "album": album, "autocorrect": "1"]
        )
        return response.album.toDetails()
    }

    /// Завантаження картинки (обкладинки) у фоновому режимі.
    func imageData(from url: URL) async throws -> Data {
        let (data, response) = try await load(url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw MusicAPIError.server("HTTP \(http.statusCode)")
        }
        return data
    }

    // MARK: Загальний запит

    private func request<T: Decodable>(method: String, parameters: [String: String]) async throws -> T {
        guard !apiKey.isEmpty else { throw MusicAPIError.missingAPIKey }

        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "method", value: method),
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "format", value: "json")
        ] + parameters.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }

        guard let url = components.url else { throw MusicAPIError.server("Невірна адреса запиту") }

        let (data, response) = try await load(url)

        // Спершу перевіряємо, чи Last.fm не повернув помилку у своєму форматі.
        if let apiError = try? decoder.decode(LastFMErrorResponse.self, from: data) {
            throw MusicAPIError(lastFMCode: apiError.error, message: apiError.message)
        }
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw MusicAPIError.server("HTTP \(http.statusCode)")
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw MusicAPIError.decoding
        }
    }

    /// Мережевий запит з перетворенням системних помилок на зрозумілі.
    private func load(_ url: URL) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(from: url)
        } catch let error as URLError {
            switch error.code {
            case .cancelled:
                throw CancellationError()
            case .notConnectedToInternet, .networkConnectionLost, .timedOut,
                 .cannotConnectToHost, .cannotFindHost, .dataNotAllowed:
                throw MusicAPIError.noConnection
            default:
                throw MusicAPIError.server(error.localizedDescription)
            }
        }
    }
}
