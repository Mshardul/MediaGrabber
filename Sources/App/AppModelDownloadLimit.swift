import GrabberKit

extension AppModel {
    func setMaxConcurrentDownloads(_ value: Int) async {
        prefs.maxConcurrentDownloads = value
        await applyDownloadLimit()
    }

    func applyDownloadLimit() async {
        let running = rowStore.rows.filter { $0.snapshot.state == .running }.count
        if prefs.maxConcurrentDownloads < running {
            alertCenter.enqueue(AlertItem(
                level: .warning,
                text: "\(running) still running; the new limit applies as they finish.",
                replaceKey: "download-limit"
            ))
        }
        await engine.applyConcurrencyLimit()
    }
}
