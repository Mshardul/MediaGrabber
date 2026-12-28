import Foundation

extension DownloadEngine {
    static let maxProbeClientAttempts = 4

    // One shared rule for every link check: a failure another YouTube client may avoid moves on to the next client.
    func probeWithClientFailover<Output: Sendable>(
        url: String,
        passcode: String? = nil,
        run: (ExtractorContext) async -> Result<Output, MetadataError>
    ) async -> Result<Output, MetadataError> {
        var burned: Set<String> = []
        var context = await makeContext(url: url, attempt: 0, burnedClients: burned, passcode: passcode)
        var attempt = 1
        while true {
            if let client = context.playerClient {
                lastProbeClient = client
            }
            let result = await run(context)
            guard case let .failure(error) = result, error.isClientFailure, let client = context.playerClient else {
                await logProbeAttempt(url, attempt, context.playerClient, result, retrying: false)
                return result
            }
            burned.insert(client)
            let next = await makeContext(url: url, attempt: 0, burnedClients: burned, passcode: passcode)
            let hasUntried = next.playerClient.map { !burned.contains($0) } ?? false
            let retrying = hasUntried && attempt < Self.maxProbeClientAttempts && !Task.isCancelled
            await logProbeAttempt(url, attempt, client, result, retrying: retrying)
            guard retrying else {
                return result
            }
            context = next
            attempt += 1
        }
    }

    private func logProbeAttempt(
        _ url: String,
        _ attempt: Int,
        _ client: String?,
        _ result: Result<some Any, MetadataError>,
        retrying: Bool
    ) async {
        let outcome: String = switch result {
        case .success: "ok"
        case let .failure(error): error.logReason
        }
        let event = LogEvent.probeAttempt(
            url: url,
            attempt: attempt,
            client: client,
            outcome: outcome,
            retrying: retrying
        )
        await dependencies.log?.log(event, level: outcome == "ok" ? .info : .warn)
    }
}
