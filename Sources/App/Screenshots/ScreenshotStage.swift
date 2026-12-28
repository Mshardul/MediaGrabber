#if DEBUG
    import Foundation
    import GrabberKit

    // What a scene works on: the composed app, its dummies, and the time its countdowns count from.
    @MainActor
    struct ScreenshotStage {
        static let shareTipKey = "mg.shareExtensionTipDismissed"
        static let dragHintKey = DragLinkHint.dismissedKey

        let model: AppModel
        let engine: DummyEngine
        let world: DummyWorld
        let now: Date

        init(composition: ScreenshotComposition, now: Date = Date()) {
            model = composition.model
            engine = composition.engine
            world = composition.world
            self.now = now
        }

        // Returns once the app model has taken the state in; a scene's expectation fails if it never does.
        func show(_ state: DummyQueueState) async {
            let revision = engine.publish(state)
            await wait { model.rowStore.lastRevision >= revision }
        }

        func wait(until condition: () -> Bool) async {
            let deadline = ContinuousClock.now + .seconds(5)
            while !condition(), ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(10))
            }
        }

        // Puts back everything a scene may have changed, so no scene inherits from the one before.
        func reset() async {
            world.reset()
            resetOverlays()
            resetHome()
            resetSettings()
            resetTable()
            setSafariCookiesReadable(true)
            await model.refreshOnboardingState()
            await show(.empty)
        }

        func setSafariCookiesReadable(_ readable: Bool) {
            let path = model.locations.browsers.safariCookies.path
            guard FileManager.default.fileExists(atPath: path) else { return }
            do {
                try FileManager.default.setAttributes([.posixPermissions: readable ? 0o600 : 0], ofItemAtPath: path)
            } catch {
                preconditionFailure("could not change the dummy cookie file: \(error)")
            }
        }

        private func resetOverlays() {
            model.resetPasscodePrompt()
            model.openHealthCategory = nil
            model.presentedLicense = nil
            model.noteAvailableUpdate(nil)
            model.defaults.removeObject(forKey: LastCheckStore.key)
            // Health keeps what a scene set, and nothing else would clear it.
            model.healthController.setBusy(false, for: .checkStopped)
            model.healthController.inputs = HealthInputs()
            if model.pendingConfirmation != nil {
                model.resolveConfirmation(false, suppressFutures: false)
            }
            for item in model.alertCenter.items {
                model.alertCenter.dismiss(item.id)
            }
            model.bannerContent = nil
        }

        private func resetHome() {
            model.clearResolved()
            model.isProbing = false
            model.filledProbeURL = nil
            model.homeFieldText = ""
            model.page = .home
        }

        private func resetSettings() {
            ScreenshotSettingsSeed.apply(to: model.prefs)
            model.hasCompletedOnboarding = true
            model.hasGrabbedOnce = false
            model.defaults.set(true, forKey: Self.shareTipKey)
            model.defaults.set(false, forKey: Self.dragHintKey)
        }

        private func resetTable() {
            model.columnConfig = .default
            model.rowStore.activeChip = .all
            model.rowStore.clearSelection()
            model.rowStore.manualOrder = nil
            model.scrollToRowID = nil
        }
    }
#endif
