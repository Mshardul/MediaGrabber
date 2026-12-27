import Foundation

// Lets a screenshot run switch off motion and outside input without a build condition at each call site.
@MainActor
enum RunMode {
    static var isScreenshotTour: Bool {
        #if DEBUG
            ScreenshotMode.isActive
        #else
            false
        #endif
    }

    static var isUnitTesting: Bool {
        isUnitTesting(
            environment: ProcessInfo.processInfo.environment,
            arguments: CommandLine.arguments
        )
    }

    // The test runner marks its host process before the app starts, so launch can stay inert from the first line.
    static func isUnitTesting(environment: [String: String], arguments: [String]) -> Bool {
        environment["XCTestConfigurationFilePath"] != nil
            || environment["XCTestBundlePath"] != nil
            || arguments.contains { $0 == "-XCTestBundlePath" || $0.hasPrefix("-XCTestBundlePath=") }
    }

    static var isIsolatedRun: Bool {
        isScreenshotTour || isUnitTesting
    }
}
