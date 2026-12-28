import Foundation

public enum CanaryProbe {
    // Same fixture used by the opt-in live-network integration tests (MG_LIVE_TESTS=1).
    public static let url = "https://archive.org/details/BigBuckBunny_124"

    public static func liveProbe(ytDlpURL: URL) -> any MetadataProbing {
        makeProbe(ytDlpURL: ytDlpURL, runner: ProcessRunner())
    }

    // Shared with production DiagnosticsPaneModel construction so there is one line that builds this probe.
    public static func makeProbe(ytDlpURL: URL, runner: ProcessRunning, log: LogWriter? = nil) -> MetadataProbing {
        MetadataProbe(ytDlpURL: ytDlpURL, runner: runner, log: log)
    }
}
