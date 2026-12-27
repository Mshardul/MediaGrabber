import XCTest

@MainActor
func pollUntil(
    timeout: TimeInterval = 2,
    _ condition: @MainActor () -> Bool
) async throws {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if condition() {
            return
        }
        try await Task.sleep(for: .milliseconds(10))
    }
    XCTFail("condition never became true")
}
