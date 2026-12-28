enum PreferencesPane: String, CaseIterable, Hashable {
    case downloads
    case appearance
    case network
    case cookies
    case updates
    case logs
    case privacy
    case licenses
    case advanced
    case diagnostics

    var title: String {
        switch self {
        case .downloads: "Downloads"
        case .appearance: "Appearance"
        case .network: "Network"
        case .cookies: "Sign-in & cookies"
        case .updates: "Updates"
        case .logs: "Logs"
        case .privacy: "Privacy"
        case .advanced: "Advanced"
        case .diagnostics: "Diagnostics"
        case .licenses: "Licenses"
        }
    }

    var icon: IconKind {
        switch self {
        case .downloads: .folder
        case .appearance: .picture
        case .network: .connection
        case .cookies: .signIn
        case .updates: .restart
        case .logs, .licenses: .log
        case .privacy: .lock
        case .advanced: .tools
        case .diagnostics: .pulse
        }
    }

    var subtitle: String {
        switch self {
        case .downloads:
            "Defaults for new downloads. Change any of these per download on the Home screen."
        case .appearance:
            "Pick a look. Theme sets the personality; palette sets the colours."
        case .network:
            "Applied to new downloads."
        case .cookies:
            "Sign in to reach private or age-restricted videos on sites that need it."
        case .updates:
            "Check for a newer version of MediaGrabber."
        case .logs:
            "What the app records, and where to find it."
        case .privacy:
            "What MediaGrabber collects and why."
        case .advanced:
            "Reset options or remove MediaGrabber. Your downloaded files stay."
        case .diagnostics:
            "Check the app's health when something looks wrong."
        case .licenses:
            "What MediaGrabber is made of."
        }
    }

    var group: PreferencesRailGroup {
        switch self {
        case .downloads, .appearance: .general
        case .network, .cookies: .networkAndSignIn
        case .updates, .logs, .privacy, .advanced, .diagnostics, .licenses: .system
        }
    }
}

enum PreferencesRailGroup: String, CaseIterable, Hashable {
    case general
    case networkAndSignIn
    case system

    var caption: String {
        switch self {
        case .general: "General"
        case .networkAndSignIn: "Network & sign-in"
        case .system: "System"
        }
    }

    var panes: [PreferencesPane] {
        PreferencesPane.allCases.filter { $0.group == self }
    }
}
