import AppKit
import Foundation
import GrabberKit

extension AppModel {
    func stopConsumer() {
        consumerTask?.cancel()
        consumerTask = nil
    }

    var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }

    var canReplaceItself: Bool {
        InstallLocation.canReplaceItself(bundleURL: bundleURL, userApplications: locations.userApplications)
    }

    func startUpdaterIfNeeded() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        startUpdater()
    }

    func startUpdater() {
        guard canReplaceItself else { return }
        appUpdating.onVersionFound = { [weak self] version in self?.noteAvailableUpdate(version) }
        appUpdating.onCheckFailed = { [log] reason in
            Task { await log.log(.updateCheckFailed(error: reason), level: .warn) }
        }
        appUpdating.start(automaticChecks: prefs.autoCheckAppUpdates)
    }

    func startUpdaterAtLaunch() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        checkForNewVersionAtLaunch()
    }

    func checkForNewVersionAtLaunch() {
        startUpdater()
        guard canReplaceItself, prefs.autoCheckAppUpdates else { return }
        appUpdating.checkSilently()
    }

    func showLicenses() {
        page = .preferences(.licenses)
    }

    func openLicense(id: String, in bundle: Bundle = .main) async {
        guard let entry = LicenseCatalog.entries.first(where: { $0.id == id }),
              let file = bundle.url(forResource: id, withExtension: "txt", subdirectory: "Licenses")
        else {
            await log.log(.licenseTextMissing(id: id), level: .error)
            _ = await confirm(AppModelDialogs.licenseMissingNotice())
            return
        }
        let text: String
        do {
            text = try String(contentsOf: file, encoding: .utf8)
        } catch {
            await log.log(.licenseTextUnreadable(id: id, error: error.localizedDescription), level: .error)
            _ = await confirm(AppModelDialogs.licenseMissingNotice())
            return
        }
        guard !text.isEmpty else {
            await log.log(.licenseTextMissing(id: id), level: .error)
            _ = await confirm(AppModelDialogs.licenseMissingNotice())
            return
        }
        presentedLicense = LicenseDocument(
            title: entry.name,
            licenseName: entry.licenseName,
            text: text,
            projectURL: entry.projectURL
        )
    }

    func setAutomaticUpdateChecks(_ enabled: Bool) {
        appUpdating.setAutomaticChecks(enabled)
    }

    func checkForUpdates() {
        guard canReplaceItself else { return }
        startUpdaterIfNeeded()
        appUpdating.checkForUpdates()
    }

    func offerToMoveIntoApplicationsIfNeeded() async {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        guard bundleURL.lastPathComponent == "MediaGrabber.app", !canReplaceItself else { return }
        await moveIntoApplications()
    }

    func moveIntoApplications() async {
        let confirmed = await confirm(AppModelDialogs.moveToApplicationsConfirmation())
        guard confirmed else { return }
        // Every tool path is dead once the bundle moves, so the quit must be settled first.
        guard await quitCoordinator.agreeToQuit() else { return }
        let destination = InstallLocation.destination(
            bundleURL: bundleURL,
            userApplications: locations.userApplications,
            systemApplicationsWritable: FileManager.default.isWritableFile(atPath: "/Applications")
        )
        do {
            try moveBundle(bundleURL, destination)
        } catch InstallMoveError.destinationExists {
            quitCoordinator.withdrawAgreement()
            _ = await confirm(AppModelDialogs.alreadyInApplicationsNotice())
            return
        } catch {
            quitCoordinator.withdrawAgreement()
            _ = await confirm(AppModelDialogs.moveFailedNotice())
            return
        }
        await relaunch(bundlePath: destination.path)
    }

    func uninstall() async {
        let snapshot = await engine.currentSnapshot()
        let unfinished = UninstallCopy.unfinishedCount(snapshot.jobs.map(\.state))
        let waiting = snapshot.jobs.count { $0.state == .awaitingNameChoice }
        let confirmed = await confirm(
            AppModelDialogs.uninstallConfirmation(unfinished: unfinished, waiting: waiting)
        )
        guard confirmed else { return }
        stopConsumer()
        let effects = LiveUninstallEffects(
            engine: engine,
            persistence: persistence,
            locations: locations,
            bundleURL: bundleURL,
            defaults: defaults
        )
        switch await UninstallSequence.run(effects) {
        case .removed:
            quitCoordinator.abandonWithoutSaving()
            AppTermination.request()
        case .needsManualRemoval:
            revealSink.reveal([bundleURL])
            _ = await confirm(AppModelDialogs.uninstallIncompleteNotice())
            quitCoordinator.abandonWithoutSaving()
            AppTermination.request()
        case .failed:
            _ = await confirm(AppModelDialogs.uninstallFailedNotice())
            // The engine and saving are already stopped, so only a fresh launch works again.
            quitCoordinator.abandonWithoutSaving()
            await relaunch(bundlePath: bundleURL.path)
        }
    }

    // Without the helper a quit would never come back, so the app stays open and says what to do.
    private func relaunch(bundlePath: String) async {
        do {
            try relaunchApp(bundlePath)
        } catch {
            quitCoordinator.withdrawAgreement()
            await log.log(.relaunchFailed(error: error.localizedDescription))
            _ = await confirm(AppModelDialogs.relaunchFailedNotice())
        }
    }
}

final class LiveUninstallEffects: UninstallEffects, @unchecked Sendable {
    private let engine: any DownloadEngineProtocol
    private let persistence: (any QueuePersisting)?
    private let locations: AppLocations
    private let bundleURL: URL
    private let defaults: UserDefaults

    init(
        engine: any DownloadEngineProtocol,
        persistence: (any QueuePersisting)?,
        locations: AppLocations,
        bundleURL: URL,
        defaults: UserDefaults
    ) {
        self.engine = engine
        self.persistence = persistence
        self.locations = locations
        self.bundleURL = bundleURL
        self.defaults = defaults
    }

    func shutdown() async {
        await engine.shutdown()
    }

    func stopSaving() {
        persistence?.disableWrites()
    }

    func deleteFootprint() throws {
        // First: the list of working folders is part of what is removed next.
        try WorkFolderSweep.removeAll(locations: locations)
        try AppFootprint.remove(in: locations)
    }

    func clearPreferences() {
        if let domain = locations.settingsDomain {
            defaults.removePersistentDomain(forName: domain)
        } else {
            defaults.removePersistentDomain(forName: AppLocations.preferenceDomain)
            UserDefaults.standard.removePersistentDomain(forName: AppLocations.preferenceDomain)
        }
    }

    func trashBundle() throws {
        var resulting: NSURL?
        try FileManager.default.trashItem(at: bundleURL, resultingItemURL: &resulting)
    }
}
