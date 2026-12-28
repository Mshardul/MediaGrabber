import Foundation
import Observation

public enum OnboardingStepID: Sendable, CaseIterable {
    case testRun
}

public enum OnboardingStepState: Sendable, Equatable {
    case pending
    case done
    case failed
}

@MainActor
@Observable
public final class OnboardingInstaller {
    public private(set) var steps: [OnboardingStepID: OnboardingStepState]
    public private(set) var canProceedToHome: Bool

    private let probe: EnvironmentProbing
    private let makeCanaryProbe: @Sendable (URL) -> any MetadataProbing

    public init(
        log: LogWriter,
        probe: EnvironmentProbing? = nil,
        runner: ProcessRunning = ProcessRunner(),
        makeCanaryProbe: (@Sendable (URL) -> any MetadataProbing)? = nil
    ) {
        self.probe = probe ?? EnvironmentProbe(tools: .live())
        self.makeCanaryProbe = makeCanaryProbe ?? { CanaryProbe.makeProbe(ytDlpURL: $0, runner: runner, log: log) }
        steps = Dictionary(
            uniqueKeysWithValues: OnboardingStepID.allCases.map { ($0, .pending) }
        )
        canProceedToHome = false
    }

    public func check() async {
        let report = await probe.probe()
        canProceedToHome = report.isReadyForDownloads
        steps[.testRun] = report.isReadyForDownloads
            ? await runCanaryProbe(ytDlpPath: report.ytDlp?.path)
            : .pending
    }

    private func runCanaryProbe(ytDlpPath: URL?) async -> OnboardingStepState {
        guard canProceedToHome, let ytDlpPath else {
            return .pending
        }
        switch await makeCanaryProbe(ytDlpPath).probe(CanaryProbe.url) {
        case .success:
            return .done
        case .failure:
            return .failed
        }
    }
}
