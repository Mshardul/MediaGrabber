import Foundation

public final class YtDlpLocator: Sendable {
    public let url: URL
    private let readVersion: @Sendable (URL) async -> String?

    public init(
        tools: ManagedTools,
        runner: ProcessRunning,
        timeout: Duration = .seconds(5)
    ) {
        url = tools.bundledYtDlp
        readVersion = { url in
            await Self.version(of: url, runner: runner, timeout: timeout)
        }
    }

    private init(fixed url: URL) {
        self.url = url
        readVersion = { _ in nil }
    }

    public static func fixed(_ url: URL) -> YtDlpLocator {
        YtDlpLocator(fixed: url)
    }

    public func installedVersion() async -> String? {
        await readVersion(url)
    }

    private static func version(of url: URL, runner: ProcessRunning, timeout: Duration) async -> String? {
        await withTaskGroup(of: String?.self) { group in
            group.addTask { await runVersion(url, runner: runner) }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    private static func runVersion(_ url: URL, runner: ProcessRunning) async -> String? {
        let execution = runner.run(ProcessLaunch(executableURL: url, arguments: ["--version"]))
        let collector = Task { () -> String in
            var output = ""
            for await line in execution.lines {
                switch line {
                case let .stdout(text), let .stderr(text):
                    output += text + "\n"
                }
            }
            return output
        }
        let result = await execution.result()
        let output = await collector.value
        guard result.exitCode == 0, !result.wasCancelled else { return nil }
        return EnvironmentProbe.parseYtDlp(output)
    }
}
