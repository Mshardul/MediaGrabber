import Foundation

public extension ErrorClass {
    // A stable token for logs and the later diagnostics report — not user-facing.
    var key: String {
        switch self {
        case .rateLimited: "rate_limited"
        case .botCheck: "bot_check"
        case .sabrGated: "sabr_gated"
        case .formatsMissing: "formats_missing"
        case .cookieReadFailed: "cookie_read_failed"
        case .geoBlocked: "geo_blocked"
        case .private: "private"
        case .unavailable: "unavailable"
        case .ageRestricted: "age_restricted"
        case .networkDown: "network_down"
        case .diskFull: "disk_full"
        case .permissionDenied: "permission_denied"
        case .accessDenied: "access_denied"
        case .forbidden: "forbidden"
        case .incomplete: "incomplete"
        case .depMissing: "dep_missing"
        case .potProviderDown: "pot_provider_down"
        case .passcodeRequired: "passcode_required"
        case .passcodeRejected: "passcode_rejected"
        case .mediaToolsUnavailable: "media_tools_unavailable"
        case .unfinishedFile: "unfinished_file"
        case .fileCheckFailed: "file_check_failed"
        case .nameTooLong: "name_too_long"
        case .destinationUnavailable: "destination_unavailable"
        case .unknown: "unknown"
        }
    }

    var retryAfterSeconds: Int? {
        if case let .rateLimited(seconds) = self {
            return seconds
        }
        return nil
    }

    var presentation: FailurePresentation {
        FailurePresentation.for(self)
    }

    // Only YouTube uses the check, so it is never blamed for another site's refusal.
    func shown(isYouTube: Bool, shieldStatus: ShieldStatus) -> ErrorClass {
        guard self == .botCheck, isYouTube else { return self }
        return switch shieldStatus {
        case .down, .missing: .potProviderDown
        case .running, .restarting: self
        }
    }

    // The raw error line an unclassified failure carries, so the log can say what happened.
    var logDetail: String {
        guard case let .unknown(raw) = self else { return "" }
        return String(raw.prefix { !$0.isNewline }.prefix(300))
    }

    // Failures another YouTube player client may avoid, so the next attempt should not reuse the one that failed.
    var burnsPlayerClient: Bool {
        switch self {
        case .botCheck, .forbidden, .sabrGated, .formatsMissing: true
        default: false
        }
    }

    var isAutoRetryable: Bool {
        switch self {
        case .rateLimited, .networkDown, .incomplete, .unknown, .botCheck, .forbidden, .sabrGated, .formatsMissing: true
        default: false
        }
    }
}
