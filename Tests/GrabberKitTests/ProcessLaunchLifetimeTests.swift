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

    func test_stoppingKillsGrandchild() async throws {
        let withChild = ProcessLaunch(
            executableURL: URL(fileURLWithPath: "/bin/sh"),
            arguments: ["-c", "sleep 30 & echo $!; wait"]
        )
        let execution = ProcessRunner().run(withChild.stopping(withProcess: getpid()))
        let result = Task { await execution.result() }
        let found = await childID(execution)
        let grandchild = try XCTUnwrap(found)

        result.cancel()

        let gone = await waitUntilGone(grandchild)
        kill(grandchild, SIGKILL)
        XCTAssertTrue(gone)
    }

    func test_watchdogWritesNothingToStderr() async {
        let execution = ProcessRunner().run(longChild.stopping(withProcess: getpid()))
        let result = Task { await execution.result() }
        var errors: [String] = []
        for await line in execution.lines {
            switch line {
            case .stdout: result.cancel()
            case let .stderr(text): errors.append(text)
            }
        }
        _ = await result.value
        XCTAssertEqual(errors, [])
    }

    func test_theChildsExitCodeAndErrorsPassThrough() async {
        let failing = ProcessLaunch(
            executableURL: URL(fileURLWithPath: "/bin/sh"),
            arguments: ["-c", "echo broken 1>&2; exit 3"]
        )
        let execution = ProcessRunner().run(failing.stopping(withProcess: getpid()))
        var errors: [String] = []
        for await line in execution.lines {
            if case let .stderr(text) = line {
                errors.append(text)
            }
        }
        let code = await execution.result().exitCode
        XCTAssertEqual(code, 3)
        XCTAssertEqual(errors, ["broken"])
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
