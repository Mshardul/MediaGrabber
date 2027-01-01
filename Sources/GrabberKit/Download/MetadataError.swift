import Foundation

public enum MetadataError: Error, Sendable, Hashable {
    case badURL
    case unsupported
    case unavailable
    case geoBlocked
    case network
    case ytDlpMissing
    case mediaToolsUnavailable
    case launchFailed
    case malformedOutput
    case botCheck
    case clientRefused
    case ageRestricted
    case `private`
    case cookieReadFailed
    case hostBlocked
    case passcodeRequired
    case passcodeRejected
    case rateLimited
    case forbidden
    case cancelled
    case noVideos
    case unknown(raw: String)

    // One capped line: enough to diagnose from the log without asking the site again.
    public var logReason: String {
        guard case let .unknown(raw) = self else { return "\(self)" }
        return String(raw.prefix { !$0.isNewline }.prefix(300))
    }
}

extension MetadataError {
    // The probe failures that name an ErrorClass one-to-one.
    var matchingErrorClass: ErrorClass? {
        switch self {
        case .botCheck: .botCheck
        case .geoBlocked: .geoBlocked
        case .clientRefused: .sabrGated
        case .forbidden: .forbidden
        case .rateLimited: .rateLimited()
        case .ageRestricted: .ageRestricted
        case .private: .private
        case .cookieReadFailed: .cookieReadFailed
        case .passcodeRequired: .passcodeRequired
        case .passcodeRejected: .passcodeRejected
        default: nil
        }
    }
}

public extension MetadataError {
    // The failure a row would name for this one; nil for those only the paste field can have.
    var failureClass: ErrorClass? {
        switch self {
        case .unavailable: .unavailable
        case .network: .networkDown
        case .ytDlpMissing, .launchFailed: .depMissing
        case .mediaToolsUnavailable: .mediaToolsUnavailable
        case .malformedOutput: .unknown(raw: "")
        case let .unknown(raw): .unknown(raw: raw)
        default: matchingErrorClass
        }
    }
}

extension MetadataError {
    // Failures a different YouTube player client may get past; every other failure would repeat.
    var isClientFailure: Bool {
        switch self {
        case .botCheck, .clientRefused, .forbidden: true
        default: false
        }
    }

    // Whether checking the same link again could give a different answer.
    public var canRetry: Bool {
        switch self {
        case .network, .rateLimited, .cancelled, .cookieReadFailed, .botCheck, .clientRefused, .forbidden,
             .malformedOutput, .unknown: true
        default: false
        }
    }
}
