import Foundation
import GrabberKit

extension AppModel {
    static func trimmedPlaylistSourceURL(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func existingPlaylistGroupID(for dump: PlaylistDump) -> UUID? {
        let sourceURL = Self.trimmedPlaylistSourceURL(dump.sourceURL)
        let liveGroupIDs = Set(rowStore.rows.compactMap(\.snapshot.playlistGroupID))
        return playlistGroups.first(where: {
            Self.trimmedPlaylistSourceURL($0.sourceURL) == sourceURL && liveGroupIDs.contains($0.id)
        })?.id
    }

    func registerPlaylistGroup(id: UUID, for dump: PlaylistDump) async {
        let group = PersistedPlaylistGroup(
            id: id,
            title: dump.title,
            sourceURL: Self.trimmedPlaylistSourceURL(dump.sourceURL),
            isCollapsed: false
        )
        playlistGroups.append(group)
        rowStore.applyGroups(playlistGroups)
        await engine.upsertPlaylistGroup(group)
    }

    func resolveUnsupportedPlaylistLink(_ url: String) async {
        isProbing = false
        resolved = nil
        isPlaylistPickerPresented = false
        probeError = AppModelDialogs.unsupportedPlaylistLink
        await log.log(.probeCompleted(url: url, title: nil, ok: false))
    }

    func resolvePlaylist(_ url: String, serial: Int? = nil) async {
        let serial = serial ?? probeSerial
        let result = await engine.previewPlaylist(url, onWait: probeSlotWait(serial: serial))
        guard serial == probeSerial else { return }
        isProbing = false
        switch result {
        case let .success(dump):
            resolved = .playlist(dump)
            isPlaylistPickerPresented = true
            await log.log(.probeCompleted(url: url, title: dump.title, ok: true))
        case let .failure(error):
            resolved = nil
            isPlaylistPickerPresented = false
            await showProbeFailure(error, url: url)
            await log.log(.probeCompleted(url: url, title: nil, ok: false, reason: error.logReason))
        }
    }

    private func probeSlotWait(serial: Int) -> @Sendable (Date?) -> Void {
        { [weak self] next in
            Task { @MainActor [weak self] in
                guard let self, serial == probeSerial else { return }
                isAwaitingProbeSlot = next != nil
            }
        }
    }

    private func showProbeFailure(_ error: MetadataError, url: String) async {
        let snapshot = await engine.currentSnapshot()
        let isYouTube = RateHost(urlString: url).canonical == "youtube"
        let host = RateHost(urlString: url)
        let cookiesSent = !prefs.cookiesFromBrowser.isNone && SignInScopePolicy.sendsCookies(
            scope: prefs.signInScope,
            sites: prefs.signInSites,
            host: host.canonical
        )
        let advice = SignInPolicy.probeAdvice(
            for: error, host: host, cookiesConfigured: cookiesSent
        )
        probeError = AppModelDialogs.probeErrorMessage(
            for: error,
            shieldStatus: snapshot.shieldStatus,
            isYouTube: isYouTube,
            hostRate: snapshot.hostRateSummary[host]?.state
        )
        probeCanRetry = error.canRetry
        offersCheckRestart = error == .botCheck && isYouTube && snapshot.shieldStatus == .down
        if error == .passcodeRequired || error == .passcodeRejected {
            presentPasscodePrompt(forLink: url, wasRejected: error == .passcodeRejected)
        }
        if advice != .none, await addSignInSiteIfNeeded(url) == .added {
            await resolvePasted(url, supersede: true)
        }
    }

    func resolveVideo(_ url: String, serial: Int? = nil) async {
        let serial = serial ?? probeSerial
        let result = await engine.preview(url, onWait: probeSlotWait(serial: serial))
        guard serial == probeSerial else { return }
        isProbing = false
        isPlaylistPickerPresented = false
        switch result {
        case let .success(meta):
            resolved = .video(meta)
            await log.log(.probeCompleted(url: url, title: meta.title, ok: true))
        case let .failure(error):
            resolved = nil
            await showProbeFailure(error, url: url)
            await log.log(.probeCompleted(url: url, title: nil, ok: false, reason: error.logReason))
        }
    }

    func playlistSubmitItem(
        entry: PlaylistEntry,
        picker: PlaylistPickerModel,
        overrides: RunwayOverrides,
        groupID: UUID
    ) -> PlaylistSubmitItem {
        PlaylistSubmitItem(
            request: RequestBuilder.build(from: entry, prefs: prefs, overrides: overrides),
            force: picker.warnings[entry.playlistIndex] != nil,
            prefetched: RequestBuilder.prefetch(from: entry),
            playlistGroupID: groupID,
            playlistIndex: entry.playlistIndex,
            nameChoice: picker.nameChoice(for: entry.playlistIndex)
        )
    }

    func filesHere(in dump: PlaylistDump, overrides: RunwayOverrides) async -> Set<Int> {
        await PlaylistPickerModel.filesHere(dump.entries.map {
            ListedVideo(
                index: $0.playlistIndex,
                title: $0.title,
                request: RequestBuilder.build(from: $0, prefs: prefs, overrides: overrides)
            )
        })
    }

    func loadPlaylistGroups(for snapshot: QueueSnapshot) {
        syncPlaylistGroups(from: snapshot)
    }

    func syncPlaylistGroups(from snapshot: QueueSnapshot) {
        playlistGroups = snapshot.playlistGroups.map(\.asPersisted)
        rowStore.applyGroupSnapshots(snapshot.playlistGroups)
    }
}
