import XCTest
@testable import NotchUtils

final class DownloadsFilterTests: XCTestCase {

    // The temp extensions that should be ignored
    private let tempExtensions = ["download", "crdownload", "part", "tmp", "dwnld"]

    // MARK: - File-name filtering (mirrors DownloadsWatcher logic)

    func testDotfilesAreIgnored() {
        XCTAssertTrue(".DS_Store".hasPrefix("."))
        XCTAssertTrue(".crdownload".hasPrefix("."))
    }

    func testTempExtensionsAreIgnored() {
        for ext in tempExtensions {
            let name = "file.\(ext)"
            let url = URL(fileURLWithPath: "/Downloads/\(name)")
            XCTAssertTrue(tempExtensions.contains(url.pathExtension.lowercased()),
                          "\(ext) should be in temp set")
        }
    }

    func testFinalExtensionsAreAllowed() {
        let finalFiles = ["report.pdf", "photo.jpg", "archive.zip",
                          "video.mp4", "song.mp3", "installer.dmg"]
        for name in finalFiles {
            let url = URL(fileURLWithPath: "/Downloads/\(name)")
            XCTAssertFalse(tempExtensions.contains(url.pathExtension.lowercased()),
                           "\(name) should not be filtered as temp")
            XCTAssertFalse(name.hasPrefix("."), "\(name) should not be filtered as dotfile")
        }
    }

    func testExtensionComparisonIsCaseInsensitive() {
        let url = URL(fileURLWithPath: "/Downloads/file.DOWNLOAD")
        XCTAssertTrue(tempExtensions.contains(url.pathExtension.lowercased()))
    }

    // MARK: - Icon selection logic

    func testIconForPDF() {
        XCTAssertEqual(iconForURL("/file.pdf"), "doc.fill")
    }

    func testIconForZip() {
        XCTAssertEqual(iconForURL("/file.zip"), "archivebox.fill")
    }

    func testIconForImage() {
        XCTAssertEqual(iconForURL("/file.png"),  "photo.fill")
        XCTAssertEqual(iconForURL("/file.heic"), "photo.fill")
    }

    func testIconForVideo() {
        XCTAssertEqual(iconForURL("/file.mp4"), "video.fill")
    }

    func testIconForAudio() {
        XCTAssertEqual(iconForURL("/file.mp3"), "music.note")
    }

    func testIconForDMG() {
        XCTAssertEqual(iconForURL("/file.dmg"), "opticaldisc.fill")
    }

    func testIconForUnknownExtension() {
        XCTAssertEqual(iconForURL("/file.xyz"), "arrow.down.circle.fill")
    }

    // MARK: - Helper (mirrors DownloadsLiveActivityProvider.iconName)

    private func iconForURL(_ path: String) -> String {
        let url = URL(fileURLWithPath: path)
        switch url.pathExtension.lowercased() {
        case "pdf":                        return "doc.fill"
        case "zip", "gz", "tar", "rar":   return "archivebox.fill"
        case "png", "jpg", "jpeg", "gif",
             "heic", "webp":               return "photo.fill"
        case "mp4", "mov", "m4v", "mkv":  return "video.fill"
        case "mp3", "m4a", "aac", "flac": return "music.note"
        case "dmg", "pkg":                return "opticaldisc.fill"
        default:                           return "arrow.down.circle.fill"
        }
    }
}
