import Foundation
import GrabberKit

struct PlaylistPickerModel: Equatable {
    var dump: PlaylistDump
    var checked: Set<Int>
    var filter: String
    var warnings: [Int: PlaylistRowWarning]
    var showPlaylistBanner: Bool
    var filesHere: Set<Int> = []
    var filesHereChoice = NameChoice.keepBoth

    // Videos to add: skipping leaves out the ones whose file is already here.
    var submitted: Set<Int> {
        filesHereChoice == .skip ? checked.subtracting(filesHere) : checked
    }

    var showsFilesHereChoice: Bool {
        !checked.isDisjoint(with: filesHere)
    }

    func nameChoice(for index: Int) -> NameChoice? {
        filesHere.contains(index) ? filesHereChoice : nil
    }

    // A listing has no uploader or date, so a format that needs them marks nothing.
    static func filesHere(_ listed: [ListedVideo]) async -> Set<Int> {
        await Task.detached {
            Set(listed.filter { item in
                guard !item.title.isEmpty,
                      FilenameTemplate.isKnownFromListing(item.request.filenameTemplate),
                      let name = item.request.expectedName(for: MediaFields(title: item.title, id: ""))
                else { return false }
                return FileManager.default.fileExists(atPath: item.request.destFolder.appendingPathComponent(name).path)
            }.map(\.index))
        }.value
    }

    init(
        dump: PlaylistDump,
        existing: [(url: String, completed: Bool)],
        showPlaylistBanner: Bool
    ) {
        self.dump = dump
        warnings = Self.warnings(for: dump.entries, existing: existing)
        checked = Set(dump.entries.map(\.playlistIndex)).subtracting(warnings.keys)
        filter = ""
        self.showPlaylistBanner = showPlaylistBanner
    }

    var selectedCount: Int {
        checked.count
    }

    var overlapCount: Int {
        checked.reduce(0) { count, index in
            warnings[index] == .inQueue ? count + 1 : count
        }
    }

    var durationSum: Int {
        dump.entries.reduce(0) { sum, entry in
            guard checked.contains(entry.playlistIndex) else { return sum }
            return sum + (entry.durationSeconds ?? 0)
        }
    }

    var sizeSum: Int {
        dump.entries.reduce(0) { sum, entry in
            guard checked.contains(entry.playlistIndex) else { return sum }
            return sum + (entry.fileSizeBytes ?? 0)
        }
    }

    var filteredEntries: [PlaylistEntry] {
        guard !filter.isEmpty else { return dump.entries }
        return dump.entries.filter { entry in
            entry.title.localizedCaseInsensitiveContains(filter)
        }
    }

    var footerLine: String {
        var parts = ["\(selectedCount) of \(dump.entries.count) selected"]
        if overlapCount > 0 {
            parts.append("\(overlapCount) already in queue")
        }
        parts.append("≈ \(Self.durationString(durationSum))")
        if sizeSum > 0 {
            parts.append(Self.sizeString(sizeSum))
        }
        return parts.joined(separator: " · ")
    }

    mutating func selectAllFiltered() {
        for entry in filteredEntries {
            checked.insert(entry.playlistIndex)
        }
    }

    mutating func selectNoneFiltered() {
        for entry in filteredEntries {
            checked.remove(entry.playlistIndex)
        }
    }

    private static func warnings(
        for entries: [PlaylistEntry],
        existing: [(url: String, completed: Bool)]
    ) -> [Int: PlaylistRowWarning] {
        var result: [Int: PlaylistRowWarning] = [:]
        for entry in entries {
            result[entry.playlistIndex] = warning(for: entry.watchURL, existing: existing)
        }
        return result
    }

    private static func warning(
        for url: String,
        existing: [(url: String, completed: Bool)]
    ) -> PlaylistRowWarning? {
        var hasIncompleteMatch = false
        for item in existing where item.url == url {
            if item.completed {
                return .alreadySaved
            }
            hasIncompleteMatch = true
        }
        return hasIncompleteMatch ? .inQueue : nil
    }

    private static func durationString(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remainingSeconds = seconds % 60
        if hours > 0 {
            return "\(hours):\(padded(minutes)):\(padded(remainingSeconds))"
        }
        return "\(minutes):\(padded(remainingSeconds))"
    }

    private static func padded(_ value: Int) -> String {
        String(format: "%02d", value)
    }

    private static func sizeString(_ bytes: Int) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
}

struct ListedVideo: Sendable {
    let index: Int
    let title: String
    let request: DownloadRequest
}

enum PlaylistRowWarning: Equatable {
    case inQueue
    case alreadySaved
}
