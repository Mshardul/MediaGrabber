@testable import GrabberKit
import TestSupport
import XCTest

final class IntegrityCheckTests: XCTestCase {
    private let file = URL(fileURLWithPath: "/tmp/out.mp4")
    private let ffprobe = URL(fileURLWithPath: "/opt/homebrew/bin/ffprobe")
    private let video = DownloadKind.video(maxHeight: 1080)
    private let bothSelected = SelectedStreams(video: .codec("h264"), audio: .codec("aac"))

    private func videoStream(height: Int, attachedPicture: Bool = false) -> String {
        "{\"codec_type\":\"video\",\"codec_name\":\"h264\",\"height\":\(height),"
            + "\"disposition\":{\"attached_pic\":\(attachedPicture ? 1 : 0)}}"
    }

    private func audioStream(_ codec: String = "aac") -> String {
        "{\"codec_type\":\"audio\",\"codec_name\":\"\(codec)\"}"
    }

    private func json(duration: Double, streams: [String]) -> String {
        "{\"format\":{\"duration\":\"\(duration)\"},\"streams\":[\(streams.joined(separator: ","))]}"
    }

    private func verify(
        _ output: String,
        kind: DownloadKind? = nil,
        selected: SelectedStreams? = nil,
        expected: Int? = 600,
        exitCode: Int32 = 0
    ) async -> IntegrityResult {
        let fake = FakeProcessRunner()
        fake.script(.stdout(output, exitCode: exitCode), forPathEndingIn: "ffprobe")
        let sut = IntegrityCheck(runner: fake, ffprobeURL: ffprobe, isExecutable: { _ in true })
        return await sut.verify(
            file: file, kind: kind ?? video, selected: selected, expectedDurationSeconds: expected
        )
    }

    func test_withinTolerancePasses_andReadsHeight() async {
        let result = await verify(json(duration: 600, streams: [videoStream(height: 720), audioStream()]))
        XCTAssertEqual(result.verdict, .passed)
        XCTAssertEqual(result.actualQuality, "720p")
        XCTAssertTrue(result.lengthChecked)
    }

    func test_materiallyShortFails() async {
        let result = await verify(json(duration: 200, streams: [videoStream(height: 1080)]))
        XCTAssertEqual(result.verdict, .unplayable)
    }

    func test_smallAbsoluteGapUnder10sPasses() async {
        let result = await verify(json(duration: 594, streams: [videoStream(height: 720)]))
        XCTAssertEqual(result.verdict, .passed)
    }

    func test_gapOver10sButUnder5PercentPasses() async {
        let result = await verify(json(duration: 3585, streams: [videoStream(height: 1080)]), expected: 3600)
        XCTAssertEqual(result.verdict, .passed)
    }

    func test_noExpectedDurationPassesWithLengthNotChecked() async {
        let result = await verify(json(duration: 600, streams: [videoStream(height: 480)]), expected: nil)
        XCTAssertEqual(result.verdict, .passed)
        XCTAssertFalse(result.lengthChecked)
        XCTAssertEqual(result.actualQuality, "480p")
    }

    func test_videoWithoutVideoStreamFails() async {
        let result = await verify(json(duration: 600, streams: [audioStream()]))
        XCTAssertEqual(result.verdict, .unplayable)
    }

    func test_videoMissingSelectedAudioFails() async {
        let result = await verify(
            json(duration: 600, streams: [videoStream(height: 720)]), selected: bothSelected
        )
        XCTAssertEqual(result.verdict, .unplayable)
    }

    func test_selectionWithAbsentAudioPasses() async {
        let result = await verify(
            json(duration: 600, streams: [videoStream(height: 720)]),
            selected: SelectedStreams(video: .codec("h264"), audio: .absent)
        )
        XCTAssertEqual(result.verdict, .passed)
    }

    func test_unknownCodecDoesNotRequireAudio() async {
        let result = await verify(
            json(duration: 600, streams: [videoStream(height: 720)]),
            selected: SelectedStreams(video: .unknown, audio: .unknown)
        )
        XCTAssertEqual(result.verdict, .passed)
    }

    func test_coverPictureIsNotVideo() async {
        let result = await verify(
            json(duration: 600, streams: [videoStream(height: 720, attachedPicture: true), audioStream()])
        )
        XCTAssertEqual(result.verdict, .unplayable)
        XCTAssertNil(result.actualQuality)
    }

    func test_audioOnlySelectionPassesWithoutVideo() async {
        let result = await verify(
            json(duration: 600, streams: [audioStream()]),
            selected: SelectedStreams(video: .absent, audio: .codec("aac"))
        )
        XCTAssertEqual(result.verdict, .passed)
        XCTAssertNil(result.actualQuality)
    }

    func test_audioRequestIgnoresTheSelectedVideo() async {
        let result = await verify(
            json(duration: 600, streams: [audioStream("mp3")]),
            kind: .audio(format: .mp3),
            selected: bothSelected
        )
        XCTAssertEqual(result.verdict, .passed)
    }

    func test_audioInTheWrongFormatFails() async {
        let result = await verify(
            json(duration: 600, streams: [audioStream("opus")]), kind: .audio(format: .m4a)
        )
        XCTAssertEqual(result.verdict, .unplayable)
    }

    func test_shortAudioFails() async {
        let result = await verify(
            json(duration: 200, streams: [audioStream()]), kind: .audio(format: .m4a)
        )
        XCTAssertEqual(result.verdict, .unplayable)
    }

    func test_aFileFfprobeRejectsIsUnplayable() async {
        let result = await verify("", exitCode: 1)
        XCTAssertEqual(result.verdict, .unplayable)
    }

    func test_ffprobeThatCrashesCouldNotCheck() async {
        let result = await verify("garbage", exitCode: 139)
        XCTAssertEqual(result.verdict, .couldNotCheck(toolsMissing: false))
    }

    func test_missingFfprobeIsToolsMissing() async {
        let fake = FakeProcessRunner()
        let sut = IntegrityCheck(runner: fake, ffprobeURL: nil, isExecutable: { _ in true })
        let result = await sut.verify(file: file, kind: video, selected: nil, expectedDurationSeconds: 600)
        XCTAssertEqual(result.verdict, .couldNotCheck(toolsMissing: true))
        XCTAssertTrue(fake.launches.isEmpty)
    }
}
