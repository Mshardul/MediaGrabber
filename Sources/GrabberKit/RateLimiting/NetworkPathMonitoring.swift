import Foundation
import Network

public protocol NetworkPathMonitoring: Sendable {
    var stream: AsyncStream<Bool> { get }
    var currentlyOnline: Bool { get }
}

final class NWPathNetworkMonitor: NetworkPathMonitoring, @unchecked Sendable {
    typealias Sleeper = @Sendable (TimeInterval) async -> Void

    private let offlineGrace: TimeInterval
    private let onlineSettle: TimeInterval
    private let sleep: Sleeper
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "mg.network-path")
    private var lastPublished = true // touched only on `queue`
    private var pendingTask: Task<Void, Never>?
    private let continuation: AsyncStream<Bool>.Continuation
    let stream: AsyncStream<Bool>

    init(
        offlineGrace: TimeInterval,
        onlineSettle: TimeInterval,
        sleep: @escaping Sleeper = { try? await Task.sleep(for: .seconds($0)) }
    ) {
        self.offlineGrace = offlineGrace
        self.onlineSettle = onlineSettle
        self.sleep = sleep
        (stream, continuation) = AsyncStream<Bool>.makeStream()
        monitor.pathUpdateHandler = { [weak self] path in
            self?.handleRaw(satisfied: path.status == .satisfied)
        }
        monitor.start(queue: queue)
    }

    // Settles at once and publishes it, or a later change back would look like no change.
    var currentlyOnline: Bool {
        queue.sync {
            let online = monitor.currentPath.status == .satisfied
            pendingTask?.cancel()
            publish(online)
            return online
        }
    }

    func pushRawPathForTesting(satisfied: Bool) {
        queue.async { self.handleRaw(satisfied: satisfied) }
    }

    // always called on `queue`
    private func handleRaw(satisfied: Bool) {
        let grace = satisfied ? onlineSettle : offlineGrace
        pendingTask?.cancel()
        pendingTask = Task { [weak self] in
            guard let self else { return }
            await sleep(grace)
            guard !Task.isCancelled else { return }
            queue.async { self.publish(satisfied) }
        }
    }

    // always called on `queue`
    private func publish(_ online: Bool) {
        guard lastPublished != online else { return }
        lastPublished = online
        continuation.yield(online)
    }

    deinit {
        monitor.cancel()
        continuation.finish()
    }
}
