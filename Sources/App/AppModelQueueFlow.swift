import Foundation
import GrabberKit

extension AppModel {
    func acceptsAutomaticProbe(of value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard filledProbeURL == trimmed else {
            filledProbeURL = nil
            return true
        }
        filledProbeURL = nil
        return false
    }

    func applyIncomingURL(_ url: URL) async {
        filledProbeURL = url.absoluteString
        homeFieldText = url.absoluteString
        await resolvePasted(homeFieldText)
    }

    func resolvePasted(_ url: String, supersede: Bool = false) async {
        let trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard supersede || probingURL != trimmed else { return }
        probeSerial += 1
        let serial = probeSerial
        probingURL = trimmed
        defer {
            if serial == probeSerial {
                probingURL = nil
            }
        }
        isProbing = true
        isAwaitingProbeSlot = false
        probeError = nil
        probeCanRetry = false
        shieldSetup.probePrompt = nil
        resetPasscodePrompt()

        switch PlaylistLink.classify(trimmed) {
        case .youtubeUnsupported:
            await resolveUnsupportedPlaylistLink(trimmed)
        case .youtubePlaylist:
            await resolvePlaylist(trimmed, serial: serial)
        case .singleVideo:
            await resolveVideo(trimmed, serial: serial)
        }
    }

    func clearResolved() {
        probeSerial += 1
        probingURL = nil
        resolved = nil
        isProbing = false
        probeError = nil
        probeCanRetry = false
        shieldSetup.probePrompt = nil
        resetPasscodePrompt()
        isPlaylistPickerPresented = false
    }

    func reprobeCurrentLink() async {
        let text = homeFieldText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        await resolvePasted(text, supersede: true)
    }

    @discardableResult
    func grab(overrides: RunwayOverrides = RunwayOverrides()) async -> Bool {
        guard let resolved else { return false }
        guard case let .video(meta) = resolved else {
            isPlaylistPickerPresented = true
            return false
        }
        let request = RequestBuilder.build(from: meta, prefs: prefs, overrides: overrides)
        rememberLastSelection(request, overrides: overrides)
        return await submitGrab(request, metadata: meta)
    }

    @discardableResult
    func addPlaylistSelection(
        model picker: PlaylistPickerModel,
        overrides: RunwayOverrides
    ) async -> Bool {
        let entries = picker.dump.entries.filter { picker.checked.contains($0.playlistIndex) }
        guard !entries.isEmpty else { return false }

        let existingGroupID = existingPlaylistGroupID(for: picker.dump)
        let isNewGroup = existingGroupID == nil
        let groupID = existingGroupID ?? UUID()
        let items = entries.map {
            playlistSubmitItem(
                entry: $0,
                picker: picker,
                overrides: overrides,
                groupID: groupID
            )
        }
        if let first = items.first {
            rememberLastSelection(first.request, overrides: overrides)
        }
        let ids = await engine.submitPlaylistItems(items)
        guard !ids.isEmpty else { return false }
        if isNewGroup {
            await registerPlaylistGroup(id: groupID, for: picker.dump)
        }
        if let firstID = ids.first {
            setLastSubmittedJobID(firstID)
            scrollToRowID = firstID
        }
        return true
    }

    private func rememberLastSelection(
        _ request: DownloadRequest,
        overrides: RunwayOverrides
    ) {
        if let folder = overrides.destFolder {
            prefs.lastUsedDownloadFolder = folder
        }
        if let kind = overrides.kind {
            switch kind {
            case let .video(maxHeight):
                prefs.lastMediaType = .video
                prefs.lastVideoHeight = maxHeight
            case let .audio(format):
                prefs.lastMediaType = .audio
                prefs.lastAudioFormat = format
            }
        }
        switch request.audioLanguage {
        case .original:
            prefs.lastAudioLanguage = .original
        case let .code(code):
            prefs.lastAudioLanguage = .code(code)
        case .unspecified:
            break
        }
    }

    private func submitGrab(_ request: DownloadRequest, metadata: MediaMetadata) async -> Bool {
        let result = await engine.submit(request, force: false, prefetchedMetadata: metadata)
        switch result {
        case let .queued(id):
            showSubmitted(id)
            return true
        case let .duplicateExists(existing, wasCompleted):
            await log.log(.jobDuplicateSubmitPrompted(existing: existing))
            let state = await engine.currentSnapshot().jobs.first { $0.id == existing }?.state
            let canRestart = Self.endedUnfinished(state)
            let confirmed = await confirm(AppModelDialogs
                .duplicateConfirmation(wasCompleted: wasCompleted, canRestart: canRestart))
            guard confirmed else {
                await log.log(.jobDuplicateSubmitCancelled)
                if wasCompleted {
                    scrollToRowID = existing
                }
                return false
            }
            await log.log(.jobDuplicateSubmitConfirmed)
            if canRestart {
                await engine.retry(existing)
                showSubmitted(existing)
                return true
            }
            let forced = await engine.submit(request, force: true, prefetchedMetadata: metadata)
            guard case let .queued(id) = forced else { return false }
            showSubmitted(id)
            return true
        }
    }

    private func showSubmitted(_ id: UUID) {
        setLastSubmittedJobID(id)
        scrollToRowID = id
    }

    private static func endedUnfinished(_ state: JobState?) -> Bool {
        switch state {
        case .failed, .cancelled: true
        default: false
        }
    }
}
