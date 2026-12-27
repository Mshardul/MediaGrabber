import Foundation

// Turns yt-dlp's stderr from a failed link check into the failure the app reacts to.
enum ProbeFailureClassifier {
    static func classify(stderr: String, exitCode: Int32) -> MetadataError {
        if let input = launchOrInputFailure(stderr: stderr, exitCode: exitCode) {
            return input
        }
        // Warnings are logged but never decide the failure; only ERROR lines do when there are any.
        let errors = errorLines(stderr)
        let relevant = errors.isEmpty ? stderr : errors
        if let known = knownFailure(in: relevant) {
            return known
        }
        let errorLine = firstErrorLine(stderr)
        if isNetworkFailure(stderr: stderr, errorLine: errorLine) {
            return .network
        }
        if let refusal = youTubeRefusal(in: relevant) {
            return refusal
        }
        if errorLine.hasPrefix("ERROR:") {
            return .unknown(raw: errorLine)
        }
        return .unknown(raw: stderr.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    private static func launchOrInputFailure(stderr: String, exitCode: Int32) -> MetadataError? {
        if exitCode == 127, stderr.contains("launch failed:") {
            return .launchFailed
        }
        if stderr.isEmpty {
            return exitCode == 127 ? .ytDlpMissing : .unknown(raw: "exit code \(exitCode)")
        }
        if stderr.contains("is not a valid URL") {
            return .badURL
        }
        return stderr.contains("Unsupported URL") ? .unsupported : nil
    }

    private static func knownFailure(in text: String) -> MetadataError? {
        if case .cookieReadFailed = ErrorSignatures.firstMatch(in: text) {
            return .cookieReadFailed
        }
        if let signature = signatureFailure(in: text) {
            return signature
        }
        return unavailableSignatures.contains(where: text.contains) ? .unavailable : nil
    }

    // Sign-in and passcode failures: the user can fix these, so they outrank the generic unavailable check.
    private static func signatureFailure(in text: String) -> MetadataError? {
        switch ErrorSignatures.firstMatch(in: text) {
        case .ageRestricted: .ageRestricted
        case .geoBlocked: .geoBlocked
        case .private: .private
        case .passcodeRequired: .passcodeRequired
        case .passcodeRejected: .passcodeRejected
        case .rateLimited: .rateLimited
        default: nil
        }
    }

    private static func youTubeRefusal(in text: String) -> MetadataError? {
        switch ErrorSignatures.firstMatch(in: text) {
        case .botCheck: return .botCheck
        case .forbidden: return .forbidden
        default: break
        }
        return text.contains("[youtube") && isNoFormats(text) ? .clientRefused : nil
    }

    private static func isNetworkFailure(stderr: String, errorLine: String) -> Bool {
        stderr.contains("Unable to download")
            && ProgressParser.classifyStderr(errorLine) == .networkDown
    }

    private static func errorLines(_ stderr: String) -> String {
        stderr.split(separator: "\n").filter { $0.hasPrefix("ERROR:") }.joined(separator: "\n")
    }

    private static func isNoFormats(_ errorText: String) -> Bool {
        switch ErrorSignatures.firstMatch(in: errorText) {
        case .sabrGated, .formatsMissing: true
        default: false
        }
    }

    private static func firstErrorLine(_ stderr: String) -> String {
        stderr
            .split(separator: "\n")
            .first { $0.hasPrefix("ERROR:") }
            .map(String.init) ?? stderr
    }

    // Shared strings from the ErrorSignatures table plus one probe-only "logged-in" case with no download equivalent.
    private static let unavailableSignatures: [String] = sharedUnavailableSignatures
        + ["The web client only works when logged-in"]

    private static let sharedUnavailableSignatures: [String] = ErrorSignatures.table
        .filter { entry in
            switch entry.errorClass {
            case .unavailable: true
            default: false
            }
        }
        .flatMap(\.substrings)
}
