import GrabberKit
import SwiftUI

enum MainWindowPolicy {
    static let externalEvents: Set<String> = ["*"]
}

@main
struct MediaGrabberApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appModel: AppModel
    @State private var installer: OnboardingInstaller
    @State private var incomingLinks: IncomingLinkController
    #if DEBUG
        @State private var tour: ScreenshotTour?
    #endif

    init() {
        #if DEBUG
            if CommandLine.arguments.contains(ScreenshotOptions.flag) {
                let options = Self.screenshotOptions()
                let composition = Self.screenshotComposition()
                _installer = State(initialValue: composition.installer)
                _appModel = State(initialValue: composition.model)
                _incomingLinks = State(initialValue: composition.incomingLinks)
                _tour = State(initialValue: ScreenshotTour(
                    composition: composition,
                    options: options,
                    window: AppKitScreenshotWindow()
                ))
                return
            }
        #endif
        if RunMode.isUnitTesting {
            let unit = Self.unitTestApp()
            _installer = State(initialValue: unit.installer)
            _appModel = State(initialValue: unit.model)
            _incomingLinks = State(initialValue: IncomingLinkController(home: unit.model))
            return
        }
        let live = Self.liveApp()
        _installer = State(initialValue: live.installer)
        _appModel = State(initialValue: live.model)
        _incomingLinks = State(initialValue: IncomingLinkController(home: live.model))
    }

    private static func liveApp() -> (installer: OnboardingInstaller, model: AppModel) {
        let debugFlags = DebugFlags.parse(CommandLine.arguments)
        let locations = AppLocations.live()
        let settings = locations.makeSettings()
        if debugFlags.resetState {
            resetState(locations: locations, settings: settings)
        }
        let prefs = Preferences(defaults: settings, downloadsFolder: locations.downloads)
        let ytDlpLocator = YtDlpLocator(tools: .live(), runner: ProcessRunner())
        let log = LogWriter(directory: locations.logs)
        let installer = OnboardingInstaller(log: log, onCheckFinished: { passed in
            LastCheckStore(defaults: settings, log: log).save(LastCheck(passed: passed, date: Date()))
        })
        let persistence = Persistence(dir: locations.queueStore, log: log)
        let engineFlags = EngineDebugFlags(concurrencyCapOverride: debugFlags
            .concurrencyCapOverride)
        let engine = DownloadEngine(
            dependencies: .live(
                ytDlp: ytDlpLocator,
                debugFlags: engineFlags,
                log: log,
                persistence: persistence,
                locations: locations
            ),
            preferences: prefs
        )

        let columnConfig = Self.launchColumnConfig(loaded: persistence.loadColumns())
        let model = AppModel(
            engine: engine,
            prefs: prefs,
            log: log,
            locations: locations,
            defaults: settings,
            suppression: UserDefaultsSuppressionStore(defaults: settings),
            ytDlpLocator: ytDlpLocator,
            debugFlags: debugFlags,
            appUpdating: SparkleAppUpdating(defaults: settings),
            persistence: persistence,
            columnConfig: columnConfig
        )
        showSaveFailures(of: persistence, in: model)
        showLoadFailures(of: persistence, in: model)
        return (installer, model)
    }

    // The test host gets a throwaway home and starts nothing live.
    static func unitTestApp() -> (installer: OnboardingInstaller, model: AppModel) {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("MediaGrabberUnitTests-\(UUID().uuidString)", isDirectory: true)
        let domain = "\(AppLocations.preferenceDomain).tests"
        let locations = AppLocations(home: home, settingsDomain: domain)
        let settings = locations.makeSettings()
        settings.removePersistentDomain(forName: domain)
        let prefs = Preferences(defaults: settings, downloadsFolder: locations.downloads)
        let ytDlpLocator = YtDlpLocator(tools: .live(), runner: ProcessRunner())
        let log = LogWriter(directory: locations.logs)
        let installer = OnboardingInstaller(log: log)
        let engine = DownloadEngine(
            dependencies: .live(ytDlp: ytDlpLocator, log: log, locations: locations),
            preferences: prefs
        )
        let model = AppModel(
            engine: engine,
            prefs: prefs,
            log: log,
            locations: locations,
            defaults: settings,
            suppression: UserDefaultsSuppressionStore(defaults: settings),
            ytDlpLocator: ytDlpLocator,
            appUpdating: IdleAppUpdating()
        )
        return (installer, model)
    }

    private static func resetState(locations: AppLocations, settings: UserDefaults) {
        do {
            try DebugStateReset.run(
                queueStore: locations.queueStore,
                settings: settings,
                settingsDomain: locations.settingsDomain ?? AppLocations.preferenceDomain
            )
        } catch {
            FileHandle.standardError.write(Data("Reset State failed: \(error)\n".utf8))
        }
    }

    static func launchColumnConfig(loaded: ColumnConfig?) -> ColumnConfig {
        var config = loaded ?? .default
        config.clearColumnFilters()
        return config
    }

    #if DEBUG
        private static func screenshotOptions() -> ScreenshotOptions {
            guard let options = ScreenshotOptions.parse(CommandLine.arguments) else {
                let flows = ScreenshotFlow.allCases.map(\.rawValue).joined(separator: ", ")
                quitTour("an option is incomplete or unknown. Themes: aurora, tapeDeck. Flows: \(flows)")
            }
            return options
        }

        // Never falls back to the real app: a tour that cannot be isolated must not start at all.
        private static func screenshotComposition() -> ScreenshotComposition {
            do {
                let composition = try ScreenshotComposition.make(locations: .live())
                ScreenshotMode.isActive = true
                return composition
            } catch {
                quitTour("MG_HOME must name a temporary folder (\(error))")
            }
        }

        private static func quitTour(_ reason: String) -> Never {
            FileHandle.standardError.write(Data("Screenshot tour did not start: \(reason)\n".utf8))
            exit(1)
        }
    #endif

    var body: some Scene {
        WindowGroup {
            rootContent
                .theme(Theme(
                    themeKind: appModel.prefs.theme,
                    paletteKind: appModel.prefs.palette
                ))
                .preferredColorScheme(appModel.prefs.theme == .aurora ? .dark : .light)
                .environment(appModel)
                .environment(incomingLinks)
                .defaultAppStorage(appModel.defaults)
                .background {
                    if !RunMode.isIsolatedRun {
                        WindowFrameAutosave(name: "MediaGrabberMain")
                    }
                }
                .handlesExternalEvents(
                    preferring: MainWindowPolicy.externalEvents,
                    allowing: MainWindowPolicy.externalEvents
                )
                .onOpenURL { url in
                    appDelegate.open(url)
                }
                .task {
                    guard !RunMode.isUnitTesting else { return }
                    appDelegate.quitCoordinator = appModel.quitCoordinator
                    if !RunMode.isIsolatedRun {
                        appModel.askWithoutWindow = WindowlessAlert.ask
                    }
                    appModel.incomingLinkController = incomingLinks
                    await appModel.onAppear()
                    await appDelegate.attach(incomingLinks)
                    if !RunMode.isIsolatedRun {
                        await incomingLinks.applicationDidBecomeActive()
                    }
                    #if DEBUG
                        if let tour {
                            await exit(tour.run())
                        }
                    #endif
                }
        }
        .handlesExternalEvents(matching: MainWindowPolicy.externalEvents)
        .defaultSize(width: 980, height: 720)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About MediaGrabber") {
                    appModel.page = .about(.about)
                }
                .disabled(appModel.isDialogPresented)
                Button("Check for Updates…") {
                    appModel.checkForUpdates()
                }
                .disabled(!appModel.canReplaceItself || appModel.isDialogPresented)
            }
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    appModel.page = .preferences()
                }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(appModel.isDialogPresented)
            }
            #if DEBUG
                DebugMenuCommands(relauncher: AppRelauncher())
            #endif
        }
    }

    @ViewBuilder
    private var rootContent: some View {
        #if DEBUG
            if let tour {
                ScreenshotRootView(tour: tour) { content }
            } else {
                content
            }
        #else
            content
        #endif
    }

    @ViewBuilder
    private var content: some View {
        if appModel.needsOnboarding {
            OnboardingView(installer: installer) {
                Task { await appModel.completeOnboarding() }
            }
            .confirmationOverlay(appModel)
            .alertLayer(appModel.alertCenter, showsBanner: false)
        } else {
            MainWindow()
                .issuesOverlay(appModel)
                .licenseOverlay(appModel)
                .confirmationOverlay(appModel)
                .alertLayer(appModel.alertCenter, showsBanner: appModel.bannerContent != nil)
        }
    }
}
