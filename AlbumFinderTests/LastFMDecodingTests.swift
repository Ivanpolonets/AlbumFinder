import XCTest
@testable import AlbumFinder

/// Перевіряємо, що моделі правильно розбирають «незручний» JSON від Last.fm.
final class LastFMDecodingTests: XCTestCase {

    func testAlbumWithSingleTrackAndEmptyTags() throws {
        // Один трек приходить об'єктом, а не масивом; теги — порожнім рядком.
        let json = """
        {"album": {
            "name": "Single",
            "artist": "Test Artist",
            "image": [
                {"#text": "", "size": "small"},
                {"#text": "https://example.com/big.png", "size": "extralarge"}
            ],
            "listeners": "1500",
            "playcount": "9000",
            "tags": "",
            "tracks": {"track": {"name": "Only Song", "duration": 215, "@attr": {"rank": 1}}},
            "wiki": {"summary": "Great album. <a href=\\"https://www.last.fm\\">Read more on Last.fm</a>"}
        }}
        """
        let details = try JSONDecoder()
            .decode(AlbumInfoResponse.self, from: Data(json.utf8))
            .album.toDetails()

        XCTAssertEqual(details.tracks.count, 1)
        XCTAssertEqual(details.tracks.first?.title, "Only Song")
        XCTAssertEqual(details.tracks.first?.durationText, "3:35")
        XCTAssertEqual(details.listeners, 1500)
        XCTAssertTrue(details.tags.isEmpty)
        XCTAssertEqual(details.coverURL?.absoluteString, "https://example.com/big.png")
        XCTAssertEqual(details.summary, "Great album.")
    }

    func testAlbumWithTrackArrayAndNullDuration() throws {
        let json = """
        {"album": {
            "name": "LP", "artist": "Band",
            "tracks": {"track": [
                {"name": "One", "duration": null, "@attr": {"rank": 1}},
                {"name": "Two", "duration": 180, "@attr": {"rank": 2}}
            ]},
            "tags": {"tag": [{"name": "rock"}, {"name": "indie"}]}
        }}
        """
        let details = try JSONDecoder()
            .decode(AlbumInfoResponse.self, from: Data(json.utf8))
            .album.toDetails()

        XCTAssertEqual(details.tracks.map(\.title), ["One", "Two"])
        XCTAssertNil(details.tracks[0].durationText)
        XCTAssertEqual(details.tracks[1].durationText, "3:00")
        XCTAssertEqual(details.tags, ["rock", "indie"])
        XCTAssertNil(details.coverURL)
    }

    func testTopAlbumsWithNumericPlaycount() throws {
        let json = """
        {"topalbums": {"album": [
            {"name": "OK Computer", "playcount": 123456, "artist": {"name": "Radiohead"},
             "image": [{"#text": "https://example.com/m.png", "size": "medium"}]}
        ]}}
        """
        let albums = try JSONDecoder()
            .decode(TopAlbumsResponse.self, from: Data(json.utf8))
            .topalbums.album?.items ?? []

        XCTAssertEqual(albums.count, 1)
        XCTAssertEqual(albums[0].playcount?.value, 123456)
        XCTAssertEqual(albums[0].reference, AlbumRef(artist: "Radiohead", name: "OK Computer"))
    }

    func testLastFMErrorCodes() {
        XCTAssertEqual(MusicAPIError(lastFMCode: 6, message: "Artist not found"), .notFound)
        XCTAssertEqual(MusicAPIError(lastFMCode: 10, message: "Invalid API key"), .invalidAPIKey)
        XCTAssertEqual(MusicAPIError(lastFMCode: 29, message: "Rate limit"), .rateLimited)
    }
}
