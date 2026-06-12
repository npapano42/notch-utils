import XCTest
@testable import NotchUtils

final class ImageFormatTests: XCTestCase {

    // MARK: - Zone mapping

    func testZoneLeftThirdIsPNG() {
        // 0.0, 0.1, 0.32 all fall in the PNG zone
        XCTAssertEqual(ImageFormat.zone(for: 0.0),  .png)
        XCTAssertEqual(ImageFormat.zone(for: 0.1),  .png)
        XCTAssertEqual(ImageFormat.zone(for: 0.32), .png)
    }

    func testZoneMiddleThirdIsJPEG() {
        XCTAssertEqual(ImageFormat.zone(for: 0.34), .jpeg)
        XCTAssertEqual(ImageFormat.zone(for: 0.5),  .jpeg)
        XCTAssertEqual(ImageFormat.zone(for: 0.65), .jpeg)
    }

    func testZoneRightThirdIsHEIC() {
        XCTAssertEqual(ImageFormat.zone(for: 0.67), .heic)
        XCTAssertEqual(ImageFormat.zone(for: 0.9),  .heic)
        XCTAssertEqual(ImageFormat.zone(for: 1.0),  .heic)
    }

    func testZoneClampsNegativeToLeft() {
        XCTAssertEqual(ImageFormat.zone(for: -0.5), .png)
    }

    func testZoneClampsAboveOneToRight() {
        XCTAssertEqual(ImageFormat.zone(for: 1.5), .heic)
    }

    // MARK: - allCases order (zone indexing depends on this)

    func testAllCasesOrderIsPNGJPEGHEIC() {
        XCTAssertEqual(ImageFormat.allCases, [.png, .jpeg, .heic])
    }

    // MARK: - Accepted extensions

    func testCommonImageExtensionsAccepted() {
        for ext in ["png", "jpg", "jpeg", "heic", "heif", "tiff", "tif", "bmp", "gif", "webp"] {
            XCTAssertTrue(
                ImageFormat.acceptedExtensions.contains(ext),
                "Expected \(ext) to be accepted"
            )
        }
    }

    func testNonImageExtensionsRejected() {
        for ext in ["txt", "pdf", "mp4", "swift", "zip"] {
            XCTAssertFalse(
                ImageFormat.acceptedExtensions.contains(ext),
                "Expected \(ext) to be rejected"
            )
        }
    }

    // MARK: - File extensions

    func testFileExtensions() {
        XCTAssertEqual(ImageFormat.png.fileExtension,  "png")
        XCTAssertEqual(ImageFormat.jpeg.fileExtension, "jpg")
        XCTAssertEqual(ImageFormat.heic.fileExtension, "heic")
    }

    func testDisplayNames() {
        XCTAssertEqual(ImageFormat.png.displayName,  "PNG")
        XCTAssertEqual(ImageFormat.jpeg.displayName, "JPG")
        XCTAssertEqual(ImageFormat.heic.displayName, "HEIC")
    }
}
