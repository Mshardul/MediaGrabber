import GrabberKit

extension RowStore {
    func clearFilters(updating config: inout ColumnConfig) {
        activeChip = .all
        config.columnFilters = [:]
        setColumnConfig(config)
    }
}
