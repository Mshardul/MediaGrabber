import Foundation

// Deletes only folders the registry lists, so nothing the app did not make is ever touched.
public enum WorkFolderSweep {
    enum Reason: String {
        case expired, unowned
    }

    struct Outcome {
        let id: UUID
        let reason: Reason
        let error: Error?
    }

    static func run(
        jobs: [DownloadJob],
        registry: WorkFolderRegistry,
        retentionDays: Int,
        now: Date
    ) throws -> [Outcome] {
        let byID = Dictionary(jobs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return try registry.entries().compactMap { id, folder in
            let job = byID[id]
            guard WorkFolderRegistry.isReachable(folder),
                  let reason = reason(for: job, folder: folder, retentionDays: retentionDays, now: now)
            else { return nil }
            do {
                try registry.delete(folder, id: id)
                return Outcome(id: id, reason: reason, error: nil)
            } catch {
                return Outcome(id: id, reason: reason, error: error)
            }
        }
    }

    // Uninstall takes every recorded folder; one on a volume that is away stays.
    public static func removeAll(locations: AppLocations) throws {
        let registry = WorkFolderRegistry(locations: locations)
        _ = try registry.repairIfDamaged()
        for (id, folder) in try registry.entries() {
            try registry.delete(folder, id: id)
        }
    }

    private static func reason(for job: DownloadJob?, folder: URL, retentionDays: Int, now: Date) -> Reason? {
        guard let job else {
            return holdsWholeDownload(folder, retentionDays: retentionDays, now: now) ? nil : .unowned
        }
        guard case .failed = job.state, retentionDays > 0, let failedAt = job.finishedAt else { return nil }
        return now.timeIntervalSince(failedAt) >= TimeInterval(retentionDays) * 86400 ? .expired : nil
    }

    // Its job may only be missing from a damaged list, so a whole download waits out the retention period.
    private static func holdsWholeDownload(_ folder: URL, retentionDays: Int, now: Date) -> Bool {
        let records = [PublishRecord.fileName, UncheckedRecord.fileName]
        guard records
            .contains(where: { FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path) })
        else { return false }
        guard retentionDays > 0 else { return true }
        let changed = (try? folder.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        return now.timeIntervalSince(changed ?? now) < TimeInterval(retentionDays) * 86400
    }
}
