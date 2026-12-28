@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelLicenseTests: XCTestCase {
    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var folder: URL!

    override func setUp() async throws {
        suiteName = "mg.license.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        folder = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-licenses-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: folder.appendingPathComponent("Contents/Resources/Licenses"),
            withIntermediateDirectories: true
        )
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: folder)
    }

    private func makeModel() -> AppModel {
        AppModelTestHelpers.makeModel(defaults: defaults, logDirectory: folder.appendingPathComponent("logs"))
    }

    func test_openLicense_presentsTheBundledText() async throws {
        let file = folder.appendingPathComponent("Contents/Resources/Licenses/ffmpeg.txt")
        try Data("lgpl".utf8).write(to: file)
        let model = makeModel()
        try await model.openLicense(id: "ffmpeg", in: XCTUnwrap(Bundle(url: folder)))
        XCTAssertEqual(model.presentedLicense?.title, "FFmpeg")
        XCTAssertEqual(model.presentedLicense?.text, "lgpl")
        XCTAssertTrue(model.isDialogPresented)
    }

    func test_openLicense_missingText_showsANotice() async throws {
        let model = makeModel()
        var asked: [ConfirmationRequest] = []
        model.askWithoutWindow = { request in
            asked.append(request)
            return true
        }
        try await model.openLicense(id: "ffmpeg", in: XCTUnwrap(Bundle(url: folder)))
        XCTAssertNil(model.presentedLicense)
        XCTAssertEqual(asked.map(\.title), ["Couldn\u{2019}t open the license"])
        XCTAssertEqual(asked.map(\.message), ["Its text is missing from this copy of MediaGrabber."])
    }

    func test_everyCatalogueEntry_hasABundledText() throws {
        for entry in LicenseCatalog.entries {
            let file = try XCTUnwrap(
                Bundle.main.url(forResource: entry.id, withExtension: "txt", subdirectory: "Licenses"),
                "no text for \(entry.id)"
            )
            XCTAssertFalse(try String(contentsOf: file, encoding: .utf8).isEmpty, entry.id)
        }
    }
}
