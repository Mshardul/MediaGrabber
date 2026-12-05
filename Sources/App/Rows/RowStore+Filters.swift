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
}
