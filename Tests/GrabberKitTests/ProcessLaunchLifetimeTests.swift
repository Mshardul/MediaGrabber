@testable import GrabberKit
import XCTest

final class ProcessLaunchLifetimeTests: XCTestCase {
    private let longChild = ProcessLaunch(
        executableURL: URL(fileURLWithPath: "/bin/sh"),
        arguments: ["-c", "echo $$; exec sleep 30"]
    )

    private func childID(_ execution: ProcessExecution) async -> pid_t? {
        for await line in execution.lines {
            if case let .stdout(text) = line {
                return pid_t(text)
            }
        }
        return nil
    }

    private func waitUntilGone(_ pid: pid_t) async -> Bool {
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            if kill(pid, 0) != 0 {
                return true
            }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    func test_childStopsWhenTheWatchedProcessDies() async throws {
        let parent = Process()
        parent.executableURL = URL(fileURLWithPath: "/bin/sleep")
        parent.arguments = ["30"]
        try parent.run()
        let execution = ProcessRunner().run(longChild.stopping(withProcess: parent.processIdentifier))
        let result = Task { await execution.result() }
        let found = await childID(execution)
        let child = try XCTUnwrap(found)

        kill(parent.processIdentifier, SIGKILL)
        parent.waitUntilExit()

        let gone = await waitUntilGone(child)
        result.cancel()
        XCTAssertTrue(gone)
    }

    func test_aChildThatIgnoresTheStopRequestIsForced() async throws {
        let stubborn = ProcessLaunch(
            executableURL: URL(fileURLWithPath: "/bin/sh"),
            arguments: ["-c", "trap '' TERM; echo $$; exec sleep 30"]
        )
        let execution = ProcessRunner().run(stubborn.stopping(withProcess: getpid()))
        let result = Task { await execution.result() }
        let found = await childID(execution)
        let child = try XCTUnwrap(found)

        result.cancel()

        let gone = await waitUntilGone(child)
        XCTAssertTrue(gone)
    }

    func test_cancellingStillStopsTheChild() async throws {
        let execution = ProcessRunner().run(longChild.stopping(withProcess: getpid()))
        let result = Task { await execution.result() }
        let found = await childID(execution)
        let child = try XCTUnwrap(found)

        result.cancel()

        let gone = await waitUntilGone(child)
        XCTAssertTrue(gone)
    }
}
