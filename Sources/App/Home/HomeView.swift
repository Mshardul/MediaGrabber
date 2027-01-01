import GrabberKit
import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme
    @State private var mediaType: MediaType = .video
    @State private var videoHeight = 1080
    @State private var audioFormat: AudioFormat = .m4a
    @State private var selectedTrackID = "default"
    @State private var destFolder = URL(fileURLWithPath: "/")
    @State private var seeded = false
    @State private var probeTask: Task<Void, Never>?
    @State private var playlistPickerModel: PlaylistPickerModel?

    var body: some View {
        @Bindable var appModel = appModel
        return Group {
            if appModel.showsTable {
                tableLayout
            } else {
                firstRunLayout
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            seedFromPrefs()
            if appModel.isPlaylistPickerPresented {
                rebuildPlaylistPickerModel()
            }
        }
        .onChange(of: appModel.resolvedVideo) { _, meta in
            seedCatalog(meta)
        }
        .onChange(of: appModel.isPlaylistPickerPresented) { _, isPresented in
            if isPresented {
                rebuildPlaylistPickerModel()
            }
        }
        .sheet(isPresented: $appModel.isPlaylistPickerPresented) {
            if let picker = Binding($playlistPickerModel) {
                PlaylistPickerView(
                    model: picker,
                    onCancel: dismissPlaylistPicker,
                    onAdd: addPlaylistSelection
                )
                // A question raised meanwhile locks the page; the sheet covers it, so it must still close.
                .environment(\.isEnabled, true)
            }
        }
    }

    private var firstRunLayout: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: Spacing.s5) {
                hero
                pasteBlock()
                DragLinkHintView()
                FirstRunStepStrip()
            }
            .centredPage(alignment: .leading)
            Spacer(minLength: 0)
        }
    }

    private func seedFromPrefs() {
        guard !seeded else { return }
        seeded = true
        let seed = runwaySeed(from: appModel.prefs)
        mediaType = seed.mediaType
        videoHeight = seed.videoHeight
        audioFormat = seed.audioFormat
        destFolder = seed.downloadFolder
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: Spacing.s2) {
            Text("PASTE. PICK. GRAB.")
                .textRole(.kicker)
                .foregroundStyle(theme.palette.accentInk)
            Text("One link in. One file out.")
                .textRole(.hero)
                .foregroundStyle(theme.palette.headline)
        }
    }

    @ViewBuilder
    private var probeStatus: some View {
        if appModel.isProbing {
            ProbeStatusView(link: appModel.homeFieldText, isWaiting: appModel.isAwaitingProbeSlot)
        }
    }

    private func pasteBlock() -> some View {
        pasteField
    }

    private var pasteField: some View {
        @Bindable var appModel = appModel
        return VStack(spacing: Spacing.s2) {
            if runwayAttached {
                VStack(alignment: .leading, spacing: Spacing.s2) {
                    HStack(spacing: Spacing.s3) {
                        ResolvedLinkTitle()
                        ClearLinkButton()
                    }
                    .frame(minHeight: 34)

                    ResolvedLinkDetails(
                        mediaType: mediaType,
                        videoHeight: videoHeight,
                        audioFormat: audioFormat,
                        selectedTrackID: selectedTrackID,
                        destFolder: destFolder
                    )

                    attachedRunway
                }
            } else {
                HStack(spacing: Spacing.s3) {
                    TextField("", text: $appModel.homeFieldText)
                        .textFieldStyle(.plain)
                        .textRole(.field)
                        .foregroundStyle(theme.palette.text)
                        .accessibilityLabel("Paste a link")
                        .onSubmit { Task { await resolve() } }
                        .overlay(alignment: .leading) {
                            if appModel.homeFieldText.isEmpty {
                                Text("Paste a link")
                                    .textRole(.field)
                                    .foregroundStyle(theme.palette.faint)
                                    .allowsHitTesting(false)
                            }
                        }
                    probeStatus
                }
                .frame(minHeight: 34)
                .onChange(of: appModel.homeFieldText) { _, new in autoProbe(new) }
            }

            if let error = appModel.probeError {
                Text(error)
                    .textRole(.small)
                    .foregroundStyle(theme.palette.dangerInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if appModel.probeCanRetry {
                    Button("Try again") {
                        Task { await appModel.reprobeCurrentLink() }
                    }
                    .appButton(.text, height: .compact)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if appModel.offersCheckRestart {
                    ShieldPromptButton()
                }
                if let prompt = appModel.passcodeNeeded, case .link = prompt.target {
                    Button("Enter passcode") {
                        appModel.isPasscodePromptShown = true
                    }
                    .appButton(.text, height: .compact)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(Spacing.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.palette.panel,
            in: RoundedRectangle(cornerRadius: theme.cardRadius)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.cardRadius)
                .stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth)
        )
        .shadow(color: theme.palette.glowA, radius: 1, x: 0, y: 0)
        .shadow(color: theme.palette.glowB, radius: 32, x: 0, y: 0)
    }

    private var attachedRunway: some View {
        RunwayView(
            mediaType: $mediaType,
            videoHeight: $videoHeight,
            audioFormat: $audioFormat,
            selectedTrackID: $selectedTrackID,
            destFolder: $destFolder,
            audioTracks: languagePickerTracks,
            offeredHeights: offeredHeights,
            canGrab: appModel.resolved != nil,
            onGrab: grab
        )
        .screenshotHook("home.audio") { mediaType = .audio }
    }

    private var runwayAttached: Bool {
        appModel.resolved != nil
    }

    private func resolve() async {
        probeTask?.cancel()
        await appModel.resolvePasted(appModel.homeFieldText)
    }

    private func autoProbe(_ value: String) {
        probeTask?.cancel()
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard appModel.acceptsAutomaticProbe(of: trimmed) else { return }
        guard trimmed.contains("://") else {
            appModel.clearResolved()
            return
        }
        probeTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await appModel.resolvePasted(trimmed)
        }
    }

    private func grab() {
        Task {
            let queued = await appModel.grab(overrides: runwayOverrides)
            if appModel.isPlaylistPickerPresented {
                rebuildPlaylistPickerModel()
                return
            }
            guard queued else { return }
            appModel.hasGrabbedOnce = true
            appModel.showTableView()
            appModel.homeFieldText = ""
            appModel.clearResolved()
        }
    }

    private var runwayOverrides: RunwayOverrides {
        RunwayOverrides(
            kind: selectedKind,
            destFolder: destFolder,
            audioLanguage: selectedAudioLanguage
        )
    }

    private var selectedKind: DownloadKind {
        switch mediaType {
        case .video:
            .video(maxHeight: videoHeight)
        case .audio:
            .audio(format: audioFormat)
        }
    }
}

extension HomeView {
    private var tableLayout: some View {
        @Bindable var appModel = appModel
        return VStack(spacing: 0) {
            pasteBlock()
                .padding(.horizontal, PageLayout.gutter)
                .padding(.top, PageLayout.paddingY)

            if appModel.hasGrabbedOnce {
                ShareExtensionTipView(openURLSink: appModel.openURLSink)
                    .padding(.horizontal, PageLayout.gutter)
                    .padding(.top, Spacing.s3)
            }

            HomeDownloadsTable()
                .padding(.top, Spacing.s5)
                .frame(maxHeight: .infinity)
        }
    }

    private func dismissPlaylistPicker() {
        appModel.isPlaylistPickerPresented = false
    }

    private func addPlaylistSelection() async {
        guard let playlistPickerModel, !playlistPickerModel.submitted.isEmpty else { return }
        let queued = await appModel.addPlaylistSelection(model: playlistPickerModel, overrides: runwayOverrides)
        guard queued else { return }
        appModel.hasGrabbedOnce = true
        appModel.showTableView()
        appModel.homeFieldText = ""
        appModel.clearResolved()
    }

    private func rebuildPlaylistPickerModel() {
        guard case let .playlist(dump) = appModel.resolved else {
            playlistPickerModel = nil
            return
        }
        playlistPickerModel = PlaylistPickerModel(
            dump: dump,
            existing: existingPlaylistRows,
            showPlaylistBanner: showsPlaylistBanner(for: dump)
        )
        let overrides = runwayOverrides
        Task {
            let here = await appModel.filesHere(in: dump, overrides: overrides)
            guard playlistPickerModel?.dump == dump else { return }
            playlistPickerModel?.filesHere = here
        }
    }

    private var existingPlaylistRows: [(url: String, completed: Bool)] {
        appModel.rowStore.rows.map { row in
            (url: row.snapshot.url, completed: row.snapshot.state == .completed)
        }
    }

    private func showsPlaylistBanner(for dump: PlaylistDump) -> Bool {
        let liveGroupIDs = Set(appModel.rowStore.rows.compactMap(\.snapshot.playlistGroupID))
        let sourceURL = AppModel.trimmedPlaylistSourceURL(dump.sourceURL)
        return appModel.playlistGroups.contains { group in
            liveGroupIDs.contains(group.id)
                && AppModel.trimmedPlaylistSourceURL(group.sourceURL) == sourceURL
        }
    }

    private var languagePickerTracks: [AudioTrack] {
        let tracks = appModel.resolvedVideo?.audioTracks ?? []
        if tracks.isEmpty {
            return [AudioTrack(
                id: "default",
                languageCode: nil,
                label: "Default",
                isOriginal: false,
                isDefault: true
            )]
        }
        return tracks
    }

    private var offeredHeights: [Int] {
        guard let meta = appModel.resolvedVideo else {
            return VideoQualityOptions.offered(from: MediaMetadata(
                title: "",
                durationSeconds: nil,
                isPlaylist: false,
                sourceURL: ""
            ))
        }
        return VideoQualityOptions.offered(from: meta)
    }

    private var selectedAudioLanguage: AudioLanguage {
        guard appModel.resolvedVideo != nil else {
            return AudioLanguageSeed.withoutTracks(
                last: appModel.prefs.lastAudioLanguage,
                policy: appModel.prefs.defaultAudioLanguagePolicy
            )
        }
        let tracks = languagePickerTracks
        let track = tracks.first { $0.id == selectedTrackID } ?? tracks.first
        guard let track else {
            return .unspecified
        }
        return RequestBuilder.audioLanguage(from: track)
    }

    private func seedCatalog(_ meta: MediaMetadata?) {
        guard let meta else {
            // A playlist, or a cleared link, must not keep the last video's quality.
            videoHeight = appModel.prefs.startingVideoHeight
            return
        }
        videoHeight = VideoQualityOptions.seed(
            preferred: appModel.prefs.startingVideoHeight,
            offered: VideoQualityOptions.offered(from: meta)
        )
        selectedTrackID = AudioLanguageSeed.pick(
            tracks: meta.audioTracks,
            last: appModel.prefs.lastAudioLanguage,
            policy: appModel.prefs.defaultAudioLanguagePolicy
        ).id
    }
}
