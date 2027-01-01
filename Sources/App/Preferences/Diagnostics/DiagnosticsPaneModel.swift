import Foundation
import GrabberKit
import Observation

@MainActor
@Observable
final class DiagnosticsPaneModel {
    private(set) var lastCheck: LastCheck?
    private(set) var engineFacts = EngineDiagnostics()
    private(set) var isRunningCheck = false

    private let appModel: AppModel
    private let logReader: LogReading
    private let now: () -> Date

    init(appModel: AppModel, logReader: LogReading, now: @escaping () -> Date = Date.init) {
        self.appModel = appModel
        self.logReader = logReader
        self.now = now
    }

    private var store: LastCheckStore {
        LastCheckStore(defaults: appModel.defaults, log: appModel.log)
    }

    // Read on demand, so the rows follow health changes while the pane is open.
    var facts: DiagnosticsFacts {
        DiagnosticsFacts.make(DiagnosticsFacts.Sources(
            appVersion: appModel.appVersion,
            lastCheck: lastCheck,
            health: appModel.healthController.inputs,
            signIn: DiagnosticsFacts.signInRow(
                source: appModel.prefs.cookiesFromBrowser,
                resolver: CookieResolver(
                    browsers: appModel.locations.browsers,
                    fileManager: FoundationFileManager()
                )
            ),
            engine: engineFacts,
            now: now()
        ))
    }

    func load() async {
        lastCheck = await store.load()
        await refreshEngineFacts()
    }

    func refreshEngineFacts() async {
        engineFacts = await appModel.engine.diagnostics()
    }

    func runCheck() async {
        isRunningCheck = true
        defer { isRunningCheck = false }
        let report = await appModel.envProbe.probe()
        appModel.applyToolReport(report)
        var passed = false
        // Built per run, so a tool that appeared since the pane opened is used.
        if let path = report.ytDlp?.path,
           case .success = await appModel.makeCanaryProbe(path).check(CanaryProbe.url)
        {
            passed = true
        }
        let check = LastCheck(passed: passed, date: now())
        store.save(check)
        lastCheck = check
        await refreshEngineFacts()
    }

    func copyReport() async {
        await refreshEngineFacts()
        let text = facts.reportText
        appModel.pasteboard.writeString(text)
        appModel.incomingLinkController?.markAppPasteboardWrite(text)
        appModel.alertCenter.enqueue(AlertItem(level: .healthy, text: "Report copied.", replaceKey: "report-copied"))
    }

    func shareDiagnosticBundle() async {
        await refreshEngineFacts()
        let entries = DiagnosticBundle.entries(
            appLogTail: logReader.appLogTail(),
            jobLog: logReader.mostRecentJobLog(),
            report: facts.reportText
        )
        let confirmed = await appModel.confirm(AppModelDialogs.shareDiagnosticsConfirmation(entries))
        guard confirmed else { return }
        var failure: (any Error)?
        let filename = TempFileCleanup.diagnosticsFilename
        appModel.sharePresenter.share(
            data: DiagnosticBundle.archive(entries, date: now()),
            filename: filename
        ) { failure = $0 }
        appModel.incomingLinkController?.markAppPasteboardWrite(filename)
        if let failure {
            await appModel.reportShareFailure(failure)
        }
    }
}
