enum IconKind: String, CaseIterable {
    case audio
    case bell
    case check
    case clipboard
    case close
    case columns
    case connection
    case copy
    case dialogError = "dialog-error"
    case dialogInfo = "dialog-info"
    case dialogWarning = "dialog-warning"
    case disclosureClosed = "disclosure-closed"
    case disclosureOpen = "disclosure-open"
    case dragLink = "drag-link"
    case filter
    case folder
    case forceStart = "force-start"
    case gear
    case github
    case grab
    case grip
    case home
    case info
    case lanes
    case language
    case levelBlocked = "level-blocked"
    case levelHealthy = "level-healthy"
    case levelProblem = "level-problem"
    case levelWarning = "level-warning"
    case linkedin
    case lock
    case log
    case mail
    case minus
    case more
    case open
    case palette
    case pause
    case person
    case picture
    case plus
    case pointer
    case portfolio
    case proxy
    case pulse
    case quality
    case question
    case railAll = "rail-all"
    case railDone = "rail-done"
    case railDownloading = "rail-downloading"
    case railInactive = "rail-inactive"
    case restart
    case resume
    case reveal
    case search
    case share
    case signIn = "sign-in"
    case sortDown = "sort-down"
    case sortNeutral = "sort-neutral"
    case sortUp = "sort-up"
    case stateCancelled = "state-cancelled"
    case stateCompleted = "state-completed"
    case stateCooldown = "state-cooldown"
    case stateFailed = "state-failed"
    case statePaused = "state-paused"
    case stateProbing = "state-probing"
    case stateQueued = "state-queued"
    case stateWaitingForNetwork = "state-waitingForNetwork"
    case stop
    case storage
    case theme
    case tools
    case trash
    case video

    var variant: IconPalette.Variant {
        switch self {
        case .trash, .stateFailed, .dialogError: .danger
        case .dialogWarning: .warn
        case .levelHealthy: .healthy
        case .levelWarning: .warning
        case .levelProblem: .problem
        case .levelBlocked: .blocked
        default: .standard
        }
    }
}
