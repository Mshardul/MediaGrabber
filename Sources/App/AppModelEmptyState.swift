import Foundation

extension AppModel {
    var hasGrabbedOnce: Bool {
        get { defaults.bool(forKey: "mg.hasGrabbedOnce") }
        set { defaults.set(newValue, forKey: "mg.hasGrabbedOnce") }
    }

    var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: "mg.hasCompletedOnboarding") }
        set { defaults.set(newValue, forKey: "mg.hasCompletedOnboarding") }
    }

    var youtubeCheckNudgeDismissed: Bool {
        get { youtubeCheckNudgeDismissedStorage }
        set {
            youtubeCheckNudgeDismissedStorage = newValue
            defaults.set(newValue, forKey: "mg.youtubeCheckNudgeDismissed")
        }
    }

    var showsTable: Bool {
        (hasGrabbedOnce || !rowStore.rows.isEmpty) && !isGrabViewRequested
    }

    func completeOnboarding() async {
        hasCompletedOnboarding = true
        await onboardingFinished()
    }

    func showGrabView() {
        isGrabViewRequested = true
    }

    func showTableView() {
        isGrabViewRequested = false
    }
}
