import Foundation

struct QueueFile: Codable, Sendable {
    var schemaVersion: Int
    var jobs: [PersistedJob]
    var groups: [PersistedPlaylistGroup]

    init(
        schemaVersion: Int,
        jobs: [PersistedJob],
        groups: [PersistedPlaylistGroup] = []
    ) {
        self.schemaVersion = schemaVersion
        self.jobs = jobs
        self.groups = groups
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion
        case jobs
        case groups
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        jobs = try container.decode([PersistedJob].self, forKey: .jobs)
        groups = try container.decodeIfPresent([PersistedPlaylistGroup].self, forKey: .groups) ?? []
    }
}

struct HistoryFile: Codable, Sendable {
    var schemaVersion: Int
    var jobs: [PersistedJob]
}

struct ColumnsFile: Codable, Sendable {
    var schemaVersion: Int
    var config: ColumnConfig
}
