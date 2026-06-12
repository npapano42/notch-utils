import XCTest
import UniformTypeIdentifiers
import ImageIO
@testable import NotchUtils

final class ImageConverterTests: XCTestCase {

    private var tmpDir: URL!

    override func setUpWithError() throws {
        tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ImageConverterTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tmpDir)
    }

    // MARK: - Helpers

    /// Creates a small 4×4 solid-colour PNG in tmpDir and returns its URL.
    private func makeTestPNG(name: String = "test") -> URL {
        let size = CGSize(width: 4, height: 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(
            data: nil, width: 4, height: 4,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(CGColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1))
        ctx.fill(CGRect(origin: .zero, size: size))
        let image = ctx.makeImage()!

        let url = tmpDir.appendingPathComponent("\(name).png")
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, image, nil)
        CGImageDestinationFinalize(dest)
        return url
    }

    // MARK: - Round-trip tests

    func testPNGtoJPEGProducesJPEGFile() throws {
        let src = makeTestPNG()
        let out = try ImageConverter.convert(src, to: .jpeg, quality: 0.8)

        XCTAssertTrue(FileManager.default.fileExists(atPath: out.path))
        XCTAssertEqual(out.pathExtension, "jpg")

        let source = CGImageSourceCreateWithURL(out as CFURL, nil)!
        let type = CGImageSourceGetType(source)! as String
        XCTAssertTrue(type.contains("jpeg"), "Expected JPEG UTType, got \(type)")
    }

    func testPNGtoHEICProducesHEICFile() throws {
        let src = makeTestPNG()
        let out = try ImageConverter.convert(src, to: .heic, quality: 0.85)

        XCTAssertTrue(FileManager.default.fileExists(atPath: out.path))
        XCTAssertEqual(out.pathExtension, "heic")
    }

    func testPNGtoPNGProducesPNGFile() throws {
        let src = makeTestPNG(name: "roundtrip")
        let out = try ImageConverter.convert(src, to: .png)

        XCTAssertTrue(FileManager.default.fileExists(atPath: out.path))
        XCTAssertEqual(out.pathExtension, "png")
    }

    // MARK: - Output location

    func testOutputIsNextToSource() throws {
        let src = makeTestPNG()
        let out = try ImageConverter.convert(src, to: .jpeg)

        XCTAssertEqual(out.deletingLastPathComponent().path,
                       src.deletingLastPathComponent().path)
    }

    func testOutputBasenamePreserved() throws {
        let src = makeTestPNG(name: "my-photo")
        let out = try ImageConverter.convert(src, to: .jpeg)

        XCTAssertEqual(out.deletingPathExtension().lastPathComponent, "my-photo")
    }

    // MARK: - Collision suffix

    func testCollisionAppendsSuffix() throws {
        let src = makeTestPNG(name: "dup")
        // Create a pre-existing output that will collide.
        let colliding = tmpDir.appendingPathComponent("dup.jpg")
        try "placeholder".write(to: colliding, atomically: true, encoding: .utf8)

        let out = try ImageConverter.convert(src, to: .jpeg)
        XCTAssertEqual(out.lastPathComponent, "dup 2.jpg")
        XCTAssertTrue(FileManager.default.fileExists(atPath: out.path))
    }

    func testDoubleCollisionAppends3() throws {
        let src = makeTestPNG(name: "dup2")
        for name in ["dup2.jpg", "dup2 2.jpg"] {
            try "placeholder".write(
                to: tmpDir.appendingPathComponent(name),
                atomically: true, encoding: .utf8
            )
        }
        let out = try ImageConverter.convert(src, to: .jpeg)
        XCTAssertEqual(out.lastPathComponent, "dup2 3.jpg")
    }

    // MARK: - Error handling

    func testUnreadableSourceThrows() {
        let bogus = tmpDir.appendingPathComponent("nonexistent.png")
        XCTAssertThrowsError(try ImageConverter.convert(bogus, to: .jpeg)) { error in
            XCTAssertTrue(error is ConversionError)
        }
    }
}
