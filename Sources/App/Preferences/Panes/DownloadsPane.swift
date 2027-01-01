import AppKit
import GrabberKit
import SwiftUI

struct DownloadsPane: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    @State private var namingPreset: FileNamingPreset = .title
    @State private var customTemplate = ""
    @State private var refusedTemplate: String?
    @FocusState private var filenameFocused: Bool

    private static let downloadingLine = "Simultaneous downloads drop on their own if a site "
        + "rate-limits you. Some failures aren't retried."
    private static let lastUsed = "Last used"
    private static let formatLine = "Video falls back to the highest quality available "
        + "if the exact height isn't offered."

    private static let qualityLadder: [(label: String, height: Int)] = [
        ("2160p", 2160),
        ("1440p", 1440),
        ("1080p", 1080),
        ("720p", 720),
        ("480p", 480),
        ("Best available", Int.max)
    ]

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.downloads) {
            downloadingGroup(prefs)
            formatGroup(prefs)
            AfterDownloadingGroup()
        }
        .onAppear {
            namingPreset = FileNamingPreset.matching(appModel.prefs.filenameTemplate)
            customTemplate = appModel.prefs.filenameTemplate
        }
    }

    private func downloadingGroup(_ prefs: Preferences) -> some View {
        @Bindable var prefs = prefs
        return PrefGroup("Downloading", line: Self.downloadingLine) {
            PrefRow("Downloads folder", icon: .folder) {
                folderButton(prefs)
            }
            PrefRow("Simultaneous downloads", icon: .lanes) {
                SkinnedStepper(
                    value: Binding(
                        get: { prefs.maxConcurrentDownloads },
                        set: { value in Task { await appModel.setMaxConcurrentDownloads(value) } }
                    ),
                    in: 1 ... 6
                )
            }
            PrefRow("Automatic retries", icon: .restart) {
                SkinnedStepper(value: $prefs.maxAutoRetries, in: 1 ... 5)
            }
            PrefRow("Keep unfinished files", icon: .folder) {
                SkinnedPicker(
                    caption: "Keep unfinished files",
                    rows: Preferences.retentionChoices.map {
                        SkinnedPickerRow(id: $0, title: retentionLabel($0), subtitle: nil)
                    },
                    selection: $prefs.unfinishedFileRetentionDays,
                    triggerLabel: retentionLabel(prefs.unfinishedFileRetentionDays),
                    fillsWidth: true
                )
            }
            PrefRow("Clipboard detection", icon: .clipboard) {
                OnOffSegment("Clipboard detection", isOn: $prefs.detectClipboardLinks)
                    .onChange(of: prefs.detectClipboardLinks) { _, enabled in
                        Task { await appModel.setClipboardDetection(enabled) }
                    }
            }
        }
    }

    private func retentionLabel(_ days: Int) -> String {
        days == 0 ? "Never" : "\(days) days"
    }

    private func formatGroup(_ prefs: Preferences) -> some View {
        @Bindable var prefs = prefs
        return PrefGroup("Format", line: Self.formatLine) {
            startingChoiceRows(prefs)
            PrefRow("Filename format", icon: .log) {
                filenamePicker(prefs)
            }
            if namingPreset == .custom {
                PrefRow("Custom format", icon: .log) {
                    customTemplateField(prefs)
                }
            }
        }
    }

    @ViewBuilder
    private func startingChoiceRows(_ prefs: Preferences) -> some View {
        @Bindable var prefs = prefs
        PrefRow("Media type", icon: .video) {
            SkinnedSegment(
                "Default type",
                options: [MediaType?.none, .video, .audio],
                selection: $prefs.defaultMediaType
            ) { type in
                switch type {
                case .video: "Video"
                case .audio: "Audio"
                case nil: Self.lastUsed
                }
            }
        }
        PrefRow("Video quality", icon: .quality) {
            SkinnedPicker(
                caption: "Resolution",
                rows: [SkinnedPickerRow(id: Int?.none, title: Self.lastUsed, subtitle: nil)]
                    + Self.qualityLadder.map {
                        SkinnedPickerRow(id: Optional($0.height), title: $0.label, subtitle: nil)
                    },
                selection: $prefs.defaultVideoHeight,
                triggerLabel: qualityLabel(prefs.defaultVideoHeight),
                fillsWidth: true,
                screen: "prefs"
            )
        }
        PrefRow("Audio language", icon: .language) {
            SkinnedPicker(
                caption: "Language",
                rows: [AudioLanguagePolicy.lastUsed, .youtubeDefault, .original].map {
                    SkinnedPickerRow(id: $0, title: languageLabel($0), subtitle: nil)
                },
                selection: $prefs.defaultAudioLanguagePolicy,
                triggerLabel: languageLabel(prefs.defaultAudioLanguagePolicy),
                fillsWidth: true
            )
        }
        PrefRow("Audio format", icon: .audio) {
            SkinnedSegment(
                "Default audio format",
                options: [AudioFormat?.none, .m4a, .mp3],
                selection: $prefs.defaultAudioFormat
            ) { $0?.rawValue.uppercased() ?? Self.lastUsed }
        }
    }

    private func languageLabel(_ policy: AudioLanguagePolicy) -> String {
        switch policy {
        case .lastUsed: Self.lastUsed
        case .youtubeDefault: "YouTube default"
        case .original: "Original"
        }
    }

    private func qualityLabel(_ height: Int?) -> String {
        guard let height else { return Self.lastUsed }
        return Self.qualityLadder.first { $0.height == height }?.label ?? "\(height)p"
    }

    private func folderButton(_ prefs: Preferences) -> some View {
        let shown = (prefs.defaultDownloadFolder.path as NSString).abbreviatingWithTildeInPath
        return Button(shown) {
            chooseDefaultFolder(prefs)
        }
        .appButton(.standard)
        .help(shown)
    }

    private func filenamePicker(_ prefs: Preferences) -> some View {
        SkinnedPicker(
            caption: "File naming",
            rows: FileNamingPreset.allCases.map {
                SkinnedPickerRow(id: $0, title: $0.rowLabel, subtitle: $0.exampleSubtitle)
            },
            selection: Binding(
                get: { namingPreset },
                set: { applyPreset($0, prefs) }
            ),
            triggerLabel: namingPreset.rowLabel,
            fillsWidth: true
        )
    }

    private func customTemplateField(_ prefs: Preferences) -> some View {
        PrefTextField(text: $customTemplate, role: .data, isInvalid: refusedTemplate != nil)
            .focused($filenameFocused)
            .onSubmit { commitCustom(prefs) }
            .onChange(of: filenameFocused) { _, focused in
                guard !focused, namingPreset == .custom else { return }
                commitCustom(prefs)
            }
    }

    private func applyPreset(_ preset: FileNamingPreset, _ prefs: Preferences) {
        namingPreset = preset
        if let template = preset.template {
            prefs.filenameTemplate = template
            customTemplate = template
        }
    }

    private func commitCustom(_ prefs: Preferences) {
        guard customTemplate != refusedTemplate else { return }
        switch PreferenceFieldCommit.filename(draft: customTemplate, saved: prefs.filenameTemplate) {
        case let .accepted(next):
            customTemplate = next
            prefs.filenameTemplate = next
            refusedTemplate = nil
        case let .rejected(reason):
            refusedTemplate = customTemplate
            appModel.raiseFieldRejected(reason, key: "filename")
        }
    }

    private func chooseDefaultFolder(_ prefs: Preferences) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            prefs.defaultDownloadFolder = url
        }
    }
}
