import Foundation

public extension DownloadEngine {
    func preview(_ url: String, onWait: (@Sendable (Date?) -> Void)?) async -> Result<MediaMetadata, MetadataError> {
        shieldStatus = await dependencies.potProvider.status
        if queueHalts.contains(.networkDown) {
            return .failure(.network)
        }
        let host = RateHost(urlString: url)
        if rateLimiter.blocked(host: host, now: dependencies.clock.now) {
            return .failure(.hostBlocked)
        }
        let probe = dependencies.probe
        return await probeWithClientFailover(url: url) { await probe.probe(url, context: $0, onWait: onWait) }
    }

    func previewPlaylist(
        _ url: String,
        onWait: (@Sendable (Date?) -> Void)?
    ) async -> Result<PlaylistDump, MetadataError> {
        shieldStatus = await dependencies.potProvider.status
        if queueHalts.contains(.networkDown) {
            return .failure(.network)
        }
        let host = RateHost(urlString: url)
        if rateLimiter.blocked(host: host, now: dependencies.clock.now) {
            return .failure(.hostBlocked)
        }
        let probe = dependencies.probe
        return await probeWithClientFailover(url: url) { await probe.probePlaylist(url, context: $0, onWait: onWait) }
    }

    func ensureShield() async {
        await dependencies.potProvider.ensure()
        shieldStatus = await dependencies.potProvider.status
        emitSnapshot()
    }

    func restartShield() async -> Bool {
        await dependencies.potProvider.restart()
        shieldStatus = await dependencies.potProvider.status
        emitSnapshot()
        if case .running = shieldStatus {
            return true
        }
        return false
    }
}

extension DownloadEngine {
    func makeContext(
        url: String,
        attempt _: Int,
        burnedClients: Set<String> = [],
        passcode: String? = nil
    ) async -> ExtractorContext {
        let status = await dependencies.potProvider.status
        let dirs = await dependencies.potProvider.pluginDirs
        let base = await dependencies.potProvider.baseURL
        let host = RateHost(urlString: url).canonical
        let isYouTube = host == "youtube"
        let shieldUp = if case .running = status {
            true
        } else {
            false
        }
        let client: String?
        if isYouTube {
            let order = await dependencies.playerClientOrder.order()
            client = PlayerClientRotation.client(order: order, burned: burnedClients)
        } else {
            client = nil
        }
        let sendsCookies = SignInScopePolicy.sendsCookies(
            scope: preferences.signInScope,
            sites: preferences.signInSites,
            host: host
        )
        let cookie: String? = if preferences.cookiesFromBrowser.isNone || !sendsCookies {
            nil
        } else {
            CookieResolver(browsers: dependencies.cookieBrowsers, fileManager: dependencies.fileManager)
                .resolve(source: preferences.cookiesFromBrowser)
                .argument
        }
        return ExtractorContext(
            pluginDirs: dirs + BundledYtDlpPlugins.directories,
            potBaseURL: (isYouTube && shieldUp) ? base : nil,
            playerClient: client,
            cookieArgument: cookie,
            videoPassword: passcode ?? passcodes[url],
            jsRuntimeURL: isYouTube ? dependencies.nodeURL : nil
        )
    }
}

public extension DownloadEngine {
    func diagnostics() async -> EngineDiagnostics {
        let port: Int? = if case let .running(port) = await dependencies.potProvider.status {
            port
        } else {
            nil
        }
        return await EngineDiagnostics(
            helperPort: port,
            clientOrder: dependencies.playerClientOrder.order(),
            lastClient: lastProbeClient
        )
    }
}

extension DownloadEngine {
    // The helper can crash and restart on its own, so it reports its changes rather than waiting to be asked.
    func startShieldMonitoring(_ changes: AsyncStream<ShieldStatus>) {
        shieldTask = Task { [weak self] in
            for await status in changes {
                await self?.applyShieldStatus(status)
            }
        }
    }

    private func applyShieldStatus(_ status: ShieldStatus) {
        guard !isShuttingDown, status != shieldStatus else { return }
        shieldStatus = status
        bump()
        emitSnapshot()
    }
}
