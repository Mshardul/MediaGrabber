import AppKit
import Foundation
import GrabberKit
import Observation

@MainActor
@Observable
final class AppModel {
    enum Page: Equatable {
        case home
        case preferences(PreferencesPane = .downloads)
        case about(AboutTab = .about)
    }

    var page: Page = .home {
        didSet {
            if page != .preferences(.cookies), pendingCookieRetryJobID != nil {
                pendingCookieRetryJobID = nil
            }
        }
    }

    func showDiagnostics() {
        page = .preferences(.diagnostics)
    }

    private(set) var pendingCookieRetryJobID: UUID?
    private(set) var needsOnboarding = false {
        didSet {
            // Onboarding has no chips, so an open dialog would lock it with nothing to close.
            if needsOnboarding {
                openHealthCategory = nil
            }
        }
    }

    var openHealthCategory: HealthCategory?
    private(set) var latestEnvironmentReport: EnvironmentReport?
    private(set) var lastSubmittedJobID: UUID?
    private(set) var availableUpdateVersion: String?
    var presentedLicense: LicenseDocument?
    var homeFieldText = ""
    var isGrabViewRequested = false
    var filledProbeURL: String?

    var resolved: ResolvedLink?
    var probeError: String?
    var probeCanRetry = false
    var offersCheckRestart = false
    // Identifies the newest link check; a slower, older check must not overwrite the newer one's result.
    var probeSerial = 0
    var probingURL: String?
    var passcodeNeeded: PasscodePrompt?
    var isPasscodePromptShown = false {
        didSet { presentNextConfirmation() }
    }

    var isProbing = false
    var isAwaitingProbeSlot = false
    var playlistGroups: [PersistedPlaylistGroup] = []
    var isPlaylistPickerPresented = false
    var pendingConfirmation: ConfirmationRequest?
    var nameClashJobID: UUID?
    var postponedNameClashes: Set<UUID> = []
    @ObservationIgnored var askWithoutWindow: (@MainActor (ConfirmationRequest) -> Bool?)?
    var scrollToRowID: UUID?
    var bannerContent: BannerContent?
    let debugFlags: DebugFlags
    let defaults: UserDefaults

    @ObservationIgnored weak var incomingLinkController: IncomingLinkController?

    var columnConfig: ColumnConfig = .default {
        didSet {
            guard columnConfig != oldValue else { return }
            rowStore.setColumnConfig(columnConfig)
            persistence?.saveColumns(columnConfig)
        }
    }

    let rowStore = RowStore()
    let alertCenter = AlertCenter()
    let notificationRouter: any NotificationRouting
    var isAppActive: @Sendable () -> Bool = { NSApp?.isActive ?? true }
    var relaunchApp: @MainActor (_ bundlePath: String) throws -> Void = {
        try AppRelauncher().relaunch(bundlePath: $0)
    }

    var moveBundle: @MainActor (_ source: URL, _ destination: URL) throws -> Void = {
        try InstallLocation.move(bundleURL: $0, to: $1)
    }

    let prefs: Preferences
    let quitCoordinator: QuitCoordinator

    let healthController = HealthController()
    var healthChips: [HealthChip] {
        healthController.chips
    }

    var resolvedVideo: MediaMetadata? {
        guard case let .video(meta) = resolved else { return nil }
        return meta
    }

    var isHomeBusy: Bool {
        !homeFieldText.isEmpty || isProbing || isPlaylistPickerPresented
    }

    let engine: DownloadEngineProtocol
    let envProbe: EnvironmentProbing
    let ytDlpLocator: YtDlpLocator
    let log: LogWriter
    let persistence: (any QueuePersisting)?
    let revealSink: RevealSink
    let openURLSink: OpenURLSink
    let mediaOpener: any MediaOpening
    let pasteboard: any PasteboardWriting
    let appUpdating: any AppUpdating
    let bundleURL: URL
    let makeCanaryProbe: @MainActor (URL) -> any MetadataProbing
    let sharePresenter: any SharePresenting
    let settingsLink: any SettingsLinkOpening
    let locations: AppLocations
    let suppression: SuppressionStore
    var confirmations: [(request: ConfirmationRequest, continuation: CheckedContinuation<Bool, Never>)] = []
    var consumerTask: Task<Void, Never>?

    init(
        engine: DownloadEngineProtocol,
        prefs: Preferences,
        log: LogWriter,
        locations: AppLocations,
        defaults: UserDefaults,
        suppression: SuppressionStore,
        envProbe: EnvironmentProbing? = nil,
        ytDlpLocator: YtDlpLocator? = nil,
        debugFlags: DebugFlags = DebugFlags(),
        notificationRouter: any NotificationRouting = NotificationRouter(),
        revealSink: RevealSink = WorkspaceRevealSink(),
        openURLSink: OpenURLSink = WorkspaceOpenURLSink(),
        mediaOpener: any MediaOpening = WorkspaceMediaOpening(),
        appUpdating: any AppUpdating = IdleAppUpdating(),
        bundleURL: URL = Bundle.main.bundleURL,
        persistence: (any QueuePersisting)? = nil,
        columnConfig: ColumnConfig = .default,
        makeCanaryProbe: (@MainActor (URL) -> any MetadataProbing)? = nil,
        sharePresenter: any SharePresenting = SharePresenter(),
        settingsLink: any SettingsLinkOpening = WorkspaceSettingsLink(),
        pasteboard: any PasteboardWriting = SystemPasteboard()
    ) {
        self.engine = engine
        // The app log goes along, so a failed test run is recorded like any other link check.
        self.makeCanaryProbe = makeCanaryProbe ?? {
            CanaryProbe.makeProbe(ytDlpURL: $0, runner: ProcessRunner(), log: log)
        }
        self.sharePresenter = sharePresenter
        self.settingsLink = settingsLink
        self.prefs = prefs
        self.log = log
        self.envProbe = envProbe ?? EnvironmentProbe(tools: .live())
        self.ytDlpLocator = ytDlpLocator ?? YtDlpLocator(tools: .live(), runner: ProcessRunner())
        self.debugFlags = debugFlags
        self.defaults = defaults
        self.notificationRouter = notificationRouter
        self.revealSink = revealSink
        self.openURLSink = openURLSink
        self.mediaOpener = mediaOpener
        self.pasteboard = pasteboard
        self.appUpdating = appUpdating
        self.bundleURL = bundleURL
        self.locations = locations
        self.suppression = suppression
        self.persistence = persistence
        self.columnConfig = columnConfig
        rowStore.setColumnConfig(columnConfig)
        let confirmer = AppModelConfirmer()
        quitCoordinator = QuitCoordinator(
            engine: engine,
            persistence: persistence ?? NoopPersisting(),
            confirmer: confirmer
        )
        confirmer.model = self
    }

    private var didRunLaunchSetup = false

    func performLaunchSetup() async {
        TempFileCleanup.removeLeftovers()
        guard let persistence else { return }
        let active = persistence.loadQueue()
        let history = persistence.loadHistory()
        await engine.restore(active: active, history: history)
        let snapshot = await engine.currentSnapshot()
        rowStore.resync(
            snapshot,
            maxAutoRetries: prefs.maxAutoRetries
        )
        applySnapshot(snapshot)
        await engine.loadPlaylistGroupsFromPersistence()
        let withGroups = await engine.currentSnapshot()
        loadPlaylistGroups(for: withGroups)
    }

    func refreshOnboardingState() async {
        if debugFlags.forceOnboarding {
            needsOnboarding = true
            return
        }
        let report = await envProbe.probe()
        applyToolReport(report)
        needsOnboarding = !report.isReadyForDownloads || !hasCompletedOnboarding
    }

    func onboardingFinished() async {
        await engine.revalidate()
        await engine.ensureShield()
        await refreshOnboardingState()
    }

    // Tests set the report directly instead of running a probe.
    func setLatestEnvironmentReport(_ report: EnvironmentReport) {
        latestEnvironmentReport = report
    }

    func noteAvailableUpdate(_ version: String?) {
        availableUpdateVersion = version
    }

    func applyToolReport(_ report: EnvironmentReport) {
        latestEnvironmentReport = report
        healthController.update(tools: report, canReplaceItself: canReplaceItself, now: .now)
    }

    func setPendingCookieRetry(_ id: UUID?) {
        pendingCookieRetryJobID = id
    }

    // Setter lives beside the private(set) property; AppModelQueueFlow.swift calls it from the grab/resolve flow.
    func setLastSubmittedJobID(_ id: UUID?) {
        lastSubmittedJobID = id
    }

    func startConsumerIfNeeded() {
        guard consumerTask == nil else { return }
        consumerTask = Task { [weak self] in
            await self?.runConsumer()
        }
    }

    #if DEBUG
        func startConsumerForTesting() {
            startConsumerIfNeeded()
        }
    #endif

    private func runConsumer() async {
        while !Task.isCancelled {
            for await event in engine.events {
                let previousStates = Dictionary(
                    uniqueKeysWithValues: rowStore.rows.map { ($0.id, $0.snapshot.state) }
                )
                let previousGroups = Array(rowStore.groupSnapshots.values)
                rowStore.apply(
                    event,
                    maxAutoRetries: prefs.maxAutoRetries
                )
                if case let .snapshot(snapshot) = event {
                    handleJobTransitions(snapshot, previousStates: previousStates, previousGroups: previousGroups)
                    syncPlaylistGroups(from: snapshot)
                    healthController.update(snapshot: snapshot, now: .now)
                    recomputeBanner(snapshot)
                    applySnapshot(snapshot)
                }
            }
            await log.log(.consumerStreamEnded)
            try? await Task.sleep(for: .seconds(1))
            let snapshot = await engine.currentSnapshot()
            await rowStore.resync(
                snapshot,
                maxAutoRetries: prefs.maxAutoRetries
            )
            syncPlaylistGroups(from: snapshot)
        }
    }

    func applySnapshot(_ snapshot: QueueSnapshot) {
        if snapshot.queueHalt == .depMissing {
            needsOnboarding = true
        }
    }
}

extension AppModel {
    func onAppear() async {
        guard !didRunLaunchSetup else { return }
        didRunLaunchSetup = true
        await log.log(.appLaunched)
        let locator = ytDlpLocator
        let log = log
        Task {
            let version = await locator.installedVersion() ?? "unknown"
            await log.log(.toolsResolved(ytDlpVersion: version, ytDlpPath: locator.url.path))
        }
        await performLaunchSetup()
        await refreshOnboardingState()
        if !needsOnboarding {
            await engine.ensureShield()
        }
        startConsumerIfNeeded()
        await offerToMoveIntoApplicationsIfNeeded()
        startUpdaterAtLaunch()
    }
}
