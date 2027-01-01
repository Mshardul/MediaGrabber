import GrabberKit
import SwiftUI

struct PlaylistPickerView: View {
    @Binding var model: PlaylistPickerModel
    let onCancel: () -> Void
    let onAdd: () async -> Void

    @Environment(\.theme) private var theme
    @State private var isAdding = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s4) {
            header
            if model.showPlaylistBanner {
                banner
            }
            tools
            if model.showsFilesHereChoice {
                filesHereRow
            }
            list
            footer
        }
        .padding(Spacing.s5)
        .frame(minWidth: 560, idealWidth: 560, maxWidth: 560, minHeight: 520, maxHeight: 680)
        .background(theme.palette.panelSolid)
        .accessibilityElement(children: .contain)
        .screenshotHook("playlistPicker.partialSelection") {
            for entry in model.dump.entries.prefix(2) {
                toggle(entry.playlistIndex)
            }
        }
        .screenshotHook("playlistPicker.filter") {
            model.filter = model.dump.entries.last?.title.split(separator: " ").last.map(String.init) ?? ""
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text("Choose videos to download")
                .textRole(.sectionHeading)
                .foregroundStyle(theme.palette.headline)
            Text(subtitle)
                .textRole(.small)
                .foregroundStyle(theme.palette.dim)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    private var banner: some View {
        Text("This playlist is already in your queue.")
            .textRole(.smallStrong)
            .foregroundStyle(theme.palette.warn)
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.palette.panelHi, in: RoundedRectangle(cornerRadius: theme.controlRadius))
            .overlay(
                RoundedRectangle(cornerRadius: theme.controlRadius)
                    .stroke(theme.palette.warn.opacity(0.4), lineWidth: theme.hairlineWidth)
            )
    }

    private var tools: some View {
        HStack(spacing: Spacing.s2) {
            toolButton("Select all") { model.selectAllFiltered() }
            toolButton("Select none") { model.selectNoneFiltered() }
            Spacer()
            filterField
        }
    }

    private var filesHereRow: some View {
        HStack(spacing: Spacing.s3) {
            Text("Files already here")
                .textRole(.smallStrong)
                .foregroundStyle(theme.palette.text)
            SkinnedSegment(
                "Files already here",
                options: [NameChoice.keepBoth, .replace, .skip],
                selection: $model.filesHereChoice
            ) { choice in
                switch choice {
                case .keepBoth: "Keep both"
                case .replace: "Replace"
                case .skip: "Skip"
                }
            }
            .frame(width: 260)
            Spacer()
        }
    }

    private var filterField: some View {
        TextField("", text: $model.filter)
            .textFieldStyle(.plain)
            .textRole(.small)
            .foregroundStyle(theme.palette.text)
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .frame(width: 220)
            .background(theme.palette.panel, in: RoundedRectangle(cornerRadius: theme.controlRadius))
            .overlay(alignment: .leading) {
                if model.filter.isEmpty {
                    Text("filter…")
                        .textRole(.small)
                        .foregroundStyle(theme.palette.faint)
                        .padding(.leading, Spacing.s3)
                        .allowsHitTesting(false)
                }
            }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(Array(model.filteredEntries.enumerated()), id: \.element.playlistIndex) { index, entry in
                    VStack(spacing: 0) {
                        PlaylistPickerRow(
                            entry: entry,
                            isChecked: model.checked.contains(entry.playlistIndex),
                            warning: model.warnings[entry.playlistIndex],
                            isFileHere: model.filesHere.contains(entry.playlistIndex),
                            toggle: { toggle(entry.playlistIndex) }
                        )
                        if index < model.filteredEntries.count - 1 {
                            Divider()
                                .overlay(theme.palette.hair)
                                .padding(.horizontal, Spacing.s3)
                        }
                    }
                }
            }
        }
        .background(theme.palette.panelSolid)
        .overlay(
            RoundedRectangle(cornerRadius: theme.cardRadius)
                .stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth)
        )
    }

    private var footer: some View {
        HStack(spacing: Spacing.s3) {
            Text(model.footerLine)
                .textRole(.small)
                .foregroundStyle(theme.palette.dim)
            Spacer()
            Button("Cancel", action: onCancel)
                .keyboardShortcut(.cancelAction)
                .appButton(.standard)
            Button("Add \(model.submitted.count)") {
                submitSelection()
            }
            .keyboardShortcut(.defaultAction)
            .appButton(.main)
            .disabled(model.submitted.isEmpty || isAdding)
        }
    }

    private var subtitle: String {
        var parts = [model.dump.title, sourceHost]
        if let uploader = model.dump.uploader, !uploader.isEmpty {
            parts.append("by \(uploader)")
        }
        parts.append("\(model.dump.entries.count) items")
        return parts.joined(separator: " · ")
    }

    private var sourceHost: String {
        let trimmed = model.dump.sourceURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let host = URL(string: trimmed)?.host ?? trimmed
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    private func toolButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .appButton(.standard, width: .compact)
    }

    private func toggle(_ playlistIndex: Int) {
        if model.checked.contains(playlistIndex) {
            model.checked.remove(playlistIndex)
        } else {
            model.checked.insert(playlistIndex)
        }
    }

    private func submitSelection() {
        guard !model.submitted.isEmpty, !isAdding else { return }
        isAdding = true
        Task {
            await onAdd()
            isAdding = false
        }
    }
}

private struct PlaylistPickerRow: View {
    let entry: PlaylistEntry
    let isChecked: Bool
    let warning: PlaylistRowWarning?
    let isFileHere: Bool
    let toggle: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: Spacing.s3) {
                CheckboxMark(isOn: isChecked)
                thumbnail
                Text(entry.title)
                    .textRole(.bodyStrong)
                    .foregroundStyle(theme.palette.text)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: Spacing.s3)
                Text(duration)
                    .textRole(.data)
                    .foregroundStyle(theme.palette.dim)
                if let size = entry.fileSizeBytes {
                    Text(Self.sizeString(size))
                        .textRole(.data)
                        .foregroundStyle(theme.palette.dim)
                }
                if let warning {
                    Text(label(for: warning))
                        .textRole(.tableHeader)
                        .foregroundStyle(theme.palette.warn)
                }
                if isFileHere {
                    Text("File here")
                        .textRole(.tableHeader)
                        .foregroundStyle(theme.palette.warn)
                }
            }
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .contentShape(Rectangle())
        }
        .rowButton(selected: false)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isChecked ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let raw = entry.thumbnailURL, let url = URL(string: raw) {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                placeholder
            }
            .frame(width: 52, height: 30)
            .clipShape(thumbnailShape)
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: theme.controlRadius)
            .fill(theme.palette.panel)
            .frame(width: 52, height: 30)
            .overlay(
                RoundedRectangle(cornerRadius: theme.controlRadius)
                    .stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth)
            )
    }

    private var thumbnailShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.controlRadius)
    }

    private static func sizeString(_ bytes: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }

    private var duration: String {
        guard let seconds = entry.durationSeconds else { return "—" }
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remainingSeconds = seconds % 60
        if hours > 0 {
            return "\(hours):\(padded(minutes)):\(padded(remainingSeconds))"
        }
        return "\(minutes):\(padded(remainingSeconds))"
    }

    private var accessibilityLabel: String {
        [entry.title, duration, warning.map(label(for:)), isFileHere ? "File here" : nil]
            .compactMap(\.self)
            .joined(separator: ", ")
    }

    private func label(for warning: PlaylistRowWarning) -> String {
        switch warning {
        case .inQueue: "In queue"
        case .alreadySaved: "Already saved"
        }
    }

    private func padded(_ value: Int) -> String {
        String(format: "%02d", value)
    }
}
