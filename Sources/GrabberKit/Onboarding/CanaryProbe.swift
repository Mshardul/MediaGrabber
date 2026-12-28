import Foundation

public enum CanaryProbe {
    // Same fixture used by the opt-in live-network integration tests (MG_LIVE_TESTS=1).
    public static let url = "https://archive.org/details/BigBuckBunny_124"

    // Onboarding and Diagnostics build the probe here, so there is one line that does it.
    public static func makeProbe(ytDlpURL: URL, runner: ProcessRunning, log: LogWriter? = nil) -> MetadataProbing {
        MetadataProbe(ytDlpURL: ytDlpURL, runner: runner, log: log)
    }
}
