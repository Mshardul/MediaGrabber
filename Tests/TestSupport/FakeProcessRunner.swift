import Foundation
@testable import GrabberKit

public final class FakeProcessRunner: ProcessRunning, Sendable {
    public struct Script: Sendable {
        public var lines: [ProcessLine]
        public var exitCode: Int32
        public var staysRunning: Bool
        // A download that exits 0 leaves a file and reports it, as the downloader does.
        public var producesFile: Bool

        public init(
            lines: [ProcessLine] = [],
            exitCode: Int32 = 0,
            staysRunning: Bool = false,
            producesFile: Bool = true
        ) {
            self.lines = lines
            self.exitCode = exitCode
            self.staysRunning = staysRunning
            self.producesFile = producesFile
        }

        public static func stdout(_ text: String, exitCode: Int32 = 0) -> Script {
            let lines = text
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { ProcessLine.stdout(String($0)) }
            return Script(lines: lines, exitCode: exitCode)
        }

        public static func stderr(_ text: String, exitCode: Int32 = 1) -> Script {
            let lines = text
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { ProcessLine.stderr(String($0)) }
            return Script(lines: lines, exitCode: exitCode)
        }
    }

    private struct Delays {
        var perRun: Duration = .zero
        var perLine: Duration = .zero
        var stop: Duration = .zero
    }

    private struct State {
        var scripts: [String: Script] = [:]
        var orderedScripts: [String: [Script]] = [:]
        var orderedIndex: [String: Int] = [:]
        var launches: [ProcessLaunch] = []
        var maxConcurrent = 0
        var currentConcurrent = 0
        var delays = Delays()
        var cancelledCount = 0
    }

    private let box = LockedBox(State())

    public init() {}

    public var perRunDelay: Duration {
        get { box.read { $0.delays.perRun } }
        set { box.mutate { $0.delays.perRun = newValue } }
    }

    public var perLineDelay: Duration {
        get { box.read { $0.delays.perLine } }
        set { box.mutate { $0.delays.perLine = newValue } }
    }

    // How long a cancelled run takes to exit.
    public var stopDelay: Duration {
        get { box.read { $0.delays.stop } }
        set { box.mutate { $0.delays.stop = newValue } }
    }

    public var launches: [ProcessLaunch] {
        box.read { $0.launches }
    }

    public var maxConcurrent: Int {
        box.read { $0.maxConcurrent }
    }

    public var cancelledCount: Int {
        box.read { $0.cancelledCount }
    }

    public func script(_ script: Script, forPathEndingIn suffix: String) {
        box.mutate { $0.scripts[suffix] = script }
    }

    public func script(_ script: Script, forExactPath path: String) {
        box.mutate { $0.scripts[path] = script }
    }

    public func scripts(_ scripts: [Script], forPathEndingIn suffix: String) {
        box.mutate {
            $0.orderedScripts[suffix] = scripts
            $0.orderedIndex[suffix] = 0
        }
    }

    public func run(_ launch: ProcessLaunch) -> ProcessExecution {
        // A file check nobody scripted passes, and does not count as a launch.
        if launch.executableURL.lastPathComponent == "ffprobe", !hasScript(for: launch) {
            return makeExecution(script: .stdout(Self.playableFile), delays: Delays())
        }
        let (script, delays) = box.mutate { state -> (Script, Delays) in
            state.launches.append(launch)
            state.currentConcurrent += 1
            state.maxConcurrent = max(state.maxConcurrent, state.currentConcurrent)
            return (resolveScript(launch, &state), state.delays)
        }
        return makeExecution(script: finishing(script, launch), delays: delays)
    }

    private static let playableFile = "{\"format\":{\"duration\":\"36000\"},\"streams\":["
        + "{\"codec_type\":\"video\",\"height\":1080},"
        + "{\"codec_type\":\"audio\",\"codec_name\":\"aac\"},{\"codec_type\":\"audio\",\"codec_name\":\"mp3\"}]}"

    private func hasScript(for launch: ProcessLaunch) -> Bool {
        box.read { state in
            state.scripts[launch.executableURL.path] != nil
                || state.scripts[launch.executableURL.lastPathComponent] != nil
                || orderedKey(for: launch, in: state) != nil
        }
    }

    private func finishing(_ script: Script, _ launch: ProcessLaunch) -> Script {
        guard script.producesFile, script.exitCode == 0, !script.staysRunning,
              let folder = launch.currentDirectoryURL
        else { return script }
        let file = folder.appendingPathComponent("download.mp4")
        try? Data("video".utf8).write(to: file)
        var finished = script
        finished.lines += [
            .stdout("MGSEL|{\"title\":\"Clip\",\"id\":\"x\",\"vcodec\":\"h264\",\"acodec\":\"aac\"}"),
            .stdout("MGFILE|{\"filepath\":\"\(file.path)\"}")
        ]
        return finished
    }

    private func resolveScript(_ launch: ProcessLaunch, _ state: inout State) -> Script {
        if let exact = state.scripts[launch.executableURL.path] {
            return exact
        }
        if let key = orderedKey(for: launch, in: state), let list = nonEmptyList(key, state) {
            let index = min(state.orderedIndex[key] ?? 0, list.count - 1)
            state.orderedIndex[key] = (state.orderedIndex[key] ?? 0) + 1
            return list[index]
        }
        return state.scripts[launch.executableURL.lastPathComponent] ?? Script(exitCode: 127)
    }

    private func orderedKey(for launch: ProcessLaunch, in state: State) -> String? {
        state.orderedScripts.keys.first {
            launch.executableURL.path.hasSuffix($0) || launch.executableURL.lastPathComponent == $0
        }
    }

    private func nonEmptyList(_ key: String, _ state: State) -> [Script]? {
        guard let list = state.orderedScripts[key], !list.isEmpty else { return nil }
        return list
    }

    private static func stop(_ exitBox: FakeExitBox, after delay: Duration) {
        Task {
            if delay != .zero {
                try? await Task.sleep(for: delay)
            }
            exitBox.set(ProcessResult(exitCode: -15, wasCancelled: true))
        }
    }

    private func makeExecution(script: Script, delays: Delays) -> ProcessExecution {
        let (stream, continuation) = AsyncStream<ProcessLine>.makeStream()
        let exitBox = FakeExitBox()
        let box = box
        let settled = LockedBox(false)
        let markSettled: @Sendable () -> Bool = {
            settled.mutate { done in
                if done {
                    return false
                }
                done = true
                return true
            }
        }

        let emitter = Task {
            if delays.perRun != .zero {
                try? await Task.sleep(for: delays.perRun)
            }
            try Task.checkCancellation()
            for line in script.lines {
                if delays.perLine != .zero {
                    try await Task.sleep(for: delays.perLine)
                }
                continuation.yield(line)
            }
            if script.staysRunning {
                try await Task.sleep(for: .seconds(3600))
            }
            continuation.finish()
            if markSettled() {
                exitBox.set(ProcessResult(exitCode: script.exitCode, wasCancelled: false))
                box.mutate { $0.currentConcurrent -= 1 }
            }
        }

        return ProcessExecution(lines: stream) {
            await withTaskCancellationHandler {
                await exitBox.value()
            } onCancel: {
                emitter.cancel()
                continuation.finish()
                if markSettled() {
                    box.mutate {
                        $0.cancelledCount += 1
                        $0.currentConcurrent -= 1
                    }
                    Self.stop(exitBox, after: delays.stop)
                }
            }
        }
    }
}

private final class FakeExitBox: @unchecked Sendable {
    private let box = LockedBox(Storage())

    private struct Storage {
        var result: ProcessResult?
        var waiters: [CheckedContinuation<ProcessResult, Never>] = []
    }

    func set(_ value: ProcessResult) {
        let pending = box.mutate { storage -> [CheckedContinuation<ProcessResult, Never>] in
            guard storage.result == nil else { return [] }
            storage.result = value
            let waiters = storage.waiters
            storage.waiters.removeAll()
            return waiters
        }
        for waiter in pending {
            waiter.resume(returning: value)
        }
    }

    func value() async -> ProcessResult {
        await withCheckedContinuation { continuation in
            let immediate = box.mutate { storage -> ProcessResult? in
                if let result = storage.result {
                    return result
                }
                storage.waiters.append(continuation)
                return nil
            }
            if let immediate {
                continuation.resume(returning: immediate)
            }
        }
    }
}
