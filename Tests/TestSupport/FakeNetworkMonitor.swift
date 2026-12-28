import Foundation
import GrabberKit
import os

public final class FakeNetworkMonitor: NetworkPathMonitoring, @unchecked Sendable {
    private let continuation: AsyncStream<Bool>.Continuation
    public let stream: AsyncStream<Bool>
    private let online = OSAllocatedUnfairLock(initialState: true)

    public var currentlyOnline: Bool {
        online.withLock { $0 }
    }

    // The path changes but no update arrives, as when one is missed or still settling.
    public func setOnlineWithoutPublishing(_ value: Bool) {
        online.withLock { $0 = value }
    }

    public init() {
        (stream, continuation) = AsyncStream<Bool>.makeStream()
    }

    public func goOffline() {
        push(false)
    }

    public func goOnline() {
        push(true)
    }

    private func push(_ online: Bool) {
        setOnlineWithoutPublishing(online)
        continuation.yield(online)
    }
}
