import XCTest

func waitUntil(
    timeout: Duration,
    _ condition: @escaping () async -> Bool
) async throws {
    let deadline = ContinuousClock.now.advanced(by: timeout)
    while ContinuousClock.now < deadline {
        if await condition() {
            return
        }
        try await Task.sleep(for: .milliseconds(50))
    }
    if await condition() {
        return
    }
    throw WaitTimedOut()
}

private struct WaitTimedOut: Error {}
