import Foundation

struct AlwaysOnlineMonitor: NetworkPathMonitoring {
    init() {}

    var currentlyOnline: Bool {
        true
    }

    var stream: AsyncStream<Bool> {
        AsyncStream { $0.finish() } // never yields
    }
}
