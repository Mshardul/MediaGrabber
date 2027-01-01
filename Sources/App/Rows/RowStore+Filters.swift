import Foundation
import GrabberKit

extension RowStore {
    func clearFilters(updating config: inout ColumnConfig) {
        activeChip = .all
        config.columnFilters = [:]
        setColumnConfig(config)
    }

    func filterChoices(for column: ColumnID) -> [FilterChoice] {
        let values = Set(rows.map { filterValue($0, column: column) })
        if column == .destination {
            return destinationChoices(for: values)
        }
        return values.sorted().map { FilterChoice(value: $0, label: $0) }
    }

    private func destinationChoices(for paths: Set<String>) -> [FilterChoice] {
        let names = paths.map { URL(fileURLWithPath: $0).lastPathComponent }
        let clashing = Set(names.filter { name in names.filter { $0 == name }.count > 1 })
        return paths.map { path in
            let name = URL(fileURLWithPath: path).lastPathComponent
            return FilterChoice(
                value: path,
                label: clashing.contains(name) ? (path as NSString).abbreviatingWithTildeInPath : name
            )
        }
        .sorted { ($0.label, $0.value) < ($1.label, $1.value) }
    }

    func passesChip(_ row: RowModel) -> Bool {
        switch activeChip {
        case .all:
            true
        case .downloading:
            isDownloadingState(row.snapshot.state)
        case .done:
            row.snapshot.state == .completed
        case .inactive:
            isInactiveState(row.snapshot.state)
        }
    }

    private func isDownloadingState(_ state: JobState) -> Bool {
        switch state {
        case .queued, .probing, .running, .paused, .waitingForNetwork, .cooldown, .awaitingNameChoice: true
        case .completed, .cancelled, .failed: false
        }
    }

    private func isInactiveState(_ state: JobState) -> Bool {
        switch state {
        case .failed, .cancelled: true
        default: false
        }
    }

    func passesColumnFilters(_ row: RowModel) -> Bool {
        for (column, allowed) in columnConfig.columnFilters where !allowed.isEmpty {
            let value = filterValue(row, column: column)
            if !allowed.contains(value) {
                return false
            }
        }
        return true
    }

    func filterValue(_ row: RowModel, column: ColumnID) -> String {
        switch column {
        case .title: row.snapshot.title ?? "—"
        case .type: row.typeLabel
        case .quality: row.qualityLabel
        case .site: row.siteLabel
        case .status: row.statusText
        case .destination: row.snapshot.destFolder.path
        case .clientUsed: row.snapshot.playerClientUsed ?? "—"
        default: ""
        }
    }
}
