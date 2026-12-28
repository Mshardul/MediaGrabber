import Foundation

@MainActor
protocol AppUpdating: AnyObject {
    var onVersionFound: (@MainActor (String?) -> Void)? { get set }
    var onCheckFailed: (@MainActor (String) -> Void)? { get set }
    func start(automaticChecks: Bool)
    func setAutomaticChecks(_ enabled: Bool)
    func checkForUpdates()
    // Asks whether a newer release exists without showing anything.
    func checkSilently()
}

@MainActor
final class IdleAppUpdating: AppUpdating {
    var onVersionFound: (@MainActor (String?) -> Void)?
    var onCheckFailed: (@MainActor (String) -> Void)?
    func start(automaticChecks _: Bool) {}
    func setAutomaticChecks(_: Bool) {}
    func checkForUpdates() {}
    func checkSilently() {}
}
