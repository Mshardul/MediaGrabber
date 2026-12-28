import Foundation
import GrabberKit

// Everything Diagnostics shows, which is also everything a copied report holds.
struct DiagnosticsFacts {
    static let notChecked = "Not checked yet"

    let health: [DiagnosticRow]
    let technical: [DiagnosticRow]

    var reportText: String {
        (health + technical).map { "\($0.label): \($0.value)" }.joined(separator: "\n")
    }

    struct Sources {
        let appVersion: String
        let lastCheck: LastCheck?
        let health: HealthInputs
        let signIn: DiagnosticRow
        let engine: EngineDiagnostics
        let now: Date
    }

    static func make(_ sources: Sources) -> DiagnosticsFacts {
        let inputs = sources.health
        let engine = sources.engine
        return DiagnosticsFacts(
            health: [
                DiagnosticRow(label: "MediaGrabber", value: sources.appVersion),
                lastCheckRow(sources.lastCheck, now: sources.now),
                toolRow("Downloader", found: inputs.tools.map { $0.ytDlp != nil }),
                toolRow("Media tools", found: inputs.tools.map { $0.ffmpeg != nil && $0.ffprobe != nil }),
                helperRow(inputs.shield),
                sources.signIn,
                connectionRow(inputs.isOnline),
                slowdownRow(inputs)
            ],
            technical: [
                DiagnosticRow(label: "Helper port", value: engine.helperPort.map { "127.0.0.1:\($0)" } ?? "None"),
                DiagnosticRow(label: "Client order", value: engine.clientOrder.joined(separator: ", ")),
                DiagnosticRow(label: "Detected client", value: engine.lastClient ?? "None yet")
            ]
        )
    }

    static func signInRow(source: CookieSource, resolver: CookieResolver) -> DiagnosticRow {
        let label = "Browser sign-in"
        guard !source.isNone else { return DiagnosticRow(label: label, value: "Not used") }
        let name = SignInCookiesPane.displayName(for: source)
        if source == .safari {
            return switch resolver.safariAccess() {
            case .granted: DiagnosticRow(label: label, value: "\(name), readable", level: .healthy)
            case .denied: DiagnosticRow(label: label, value: "\(name), not readable", level: .warning)
            case .noContainer: DiagnosticRow(label: label, value: name)
            }
        }
        if resolver.resolve(source: source).verdict == .noProfiles {
            return DiagnosticRow(label: label, value: "\(name), not installed", level: .problem)
        }
        return DiagnosticRow(label: label, value: name, level: .healthy)
    }

    private static func lastCheckRow(_ check: LastCheck?, now: Date) -> DiagnosticRow {
        guard let check else { return DiagnosticRow(label: "Last check", value: notChecked) }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "en_US")
        let when = now.timeIntervalSince(check.date) < 60
            ? "just now"
            : formatter.localizedString(for: check.date, relativeTo: now)
        return DiagnosticRow(
            label: "Last check",
            value: "\(check.passed ? "Passed" : "Failed"), \(when)",
            level: check.passed ? .healthy : .problem
        )
    }

    private static func toolRow(_ label: String, found: Bool?) -> DiagnosticRow {
        switch found {
        case true?: DiagnosticRow(label: label, value: "Working", level: .healthy)
        case false?: DiagnosticRow(label: label, value: "Not found", level: .blocked)
        case nil: DiagnosticRow(label: label, value: notChecked)
        }
    }

    private static func helperRow(_ status: ShieldStatus?) -> DiagnosticRow {
        let label = "YouTube check"
        return switch status {
        case .running: DiagnosticRow(label: label, value: "Running", level: .healthy)
        case .restarting: DiagnosticRow(label: label, value: "Restarting", level: .warning)
        case .down: DiagnosticRow(label: label, value: "Not running", level: .problem)
        case .missing: DiagnosticRow(label: label, value: "Missing", level: .problem)
        case nil: DiagnosticRow(label: label, value: notChecked)
        }
    }

    private static func connectionRow(_ isOnline: Bool) -> DiagnosticRow {
        isOnline
            ? DiagnosticRow(label: "Connection", value: "Online", level: .healthy)
            : DiagnosticRow(label: "Connection", value: "Offline", level: .blocked)
    }

    // The level comes from the rule behind the health chips, so the two cannot disagree.
    private static func slowdownRow(_ inputs: HealthInputs) -> DiagnosticRow {
        let slowed = inputs.hostRates.filter { $0.value.state != .normal || $0.value.concurrencyReducedToOne }
        guard !slowed.isEmpty else { return DiagnosticRow(label: "Slowdowns", value: "None", level: .healthy) }
        var sites = HealthInputs()
        sites.hostRates = slowed
        let level = HealthIssueBuilder.issues(for: sites) { SiteNames.display($0.canonical) }.map(\.level).max()
        let names = slowed.keys.map { SiteNames.display($0.canonical) }.sorted()
        return DiagnosticRow(label: "Slowdowns", value: names.joined(separator: ", "), level: level)
    }
}
