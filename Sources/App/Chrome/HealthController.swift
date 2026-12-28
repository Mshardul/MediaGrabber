import Foundation
import GrabberKit
import Observation

@MainActor
@Observable
final class HealthController {
    private(set) var chips = HealthCategory.allCases.map { HealthChip(category: $0, level: nil, isBusy: false) }

    var inputs: HealthInputs {
        get { state }
        set { apply(now: .now) { $0 = newValue } }
    }

    private var state = HealthInputs()
    private var tracker = HealthTracker()
    // The category is kept so a chip stays busy while its action replaces the issue that started it.
    private var busy: [HealthIssue.ID: HealthCategory] = [:]

    func update(snapshot: QueueSnapshot, now: Date) {
        apply(now: now) {
            $0.isOnline = snapshot.isOnline
            $0.hostRates = snapshot.hostRateSummary
            $0.shield = snapshot.shieldStatus
        }
    }

    func update(tools: EnvironmentReport, canReplaceItself: Bool, now: Date) {
        apply(now: now) {
            $0.tools = tools
            $0.canReplaceItself = canReplaceItself
        }
    }

    // The list stays unsaved until the app is reopened, so this is never cleared.
    func listCannotBeSaved(file: URL, now: Date) {
        apply(now: now) { $0.unsavedListFile = file }
    }

    func issues(in category: HealthCategory) -> [HealthIssue] {
        tracker.issues(in: category)
    }

    func setBusy(_ isBusy: Bool, for id: HealthIssue.ID) {
        busy[id] = isBusy ? tracker.issues.first { $0.id == id }?.category : nil
        rebuildChips()
    }

    func isBusy(_ id: HealthIssue.ID) -> Bool {
        busy[id] != nil
    }

    private func apply(now: Date, _ change: (inout HealthInputs) -> Void) {
        change(&state)
        let issues = HealthIssueBuilder.issues(for: state) { SiteNames.display($0.canonical) }
        _ = tracker.update(issues, at: now)
        rebuildChips()
    }

    private func rebuildChips() {
        let isChecked = state.shield != nil && state.tools != nil
        chips = HealthCategory.allCases.map { category in
            HealthChip(
                category: category,
                level: isChecked ? tracker.level(of: category) : nil,
                isBusy: busy.values.contains(category)
            )
        }
    }
}
