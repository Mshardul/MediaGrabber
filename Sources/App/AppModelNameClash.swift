import Foundation
import GrabberKit

struct NameClashPrompt: Equatable {
    static let longestName = 40

    let jobID: UUID
    let fileName: String
    let hasTrash: Bool

    var message: String {
        let name = Self.shortened(fileName)
        return hasTrash ? "Replace moves “\(name)” to the Trash." : "Replace deletes “\(name)”."
    }

    // Keeps the start and the extension, the two parts that tell files apart.
    static func shortened(_ name: String) -> String {
        guard name.count > longestName else { return name }
        let fileExtension = (name as NSString).pathExtension
        let tail = fileExtension.isEmpty ? "" : "." + fileExtension
        return String(name.prefix(longestName - tail.count - 1)) + "…" + tail
    }
}

extension AppModel {
    var nameClash: NameClashPrompt? {
        guard let id = nameClashJobID,
              let snapshot = rowStore.rows.first(where: { $0.id == id })?.snapshot,
              let taken = snapshot.nameClash
        else { return nil }
        let target = snapshot.destFolder.appendingPathComponent(taken)
        return NameClashPrompt(jobID: id, fileName: target.lastPathComponent, hasTrash: TrashSupport.hasTrash(target))
    }

    // Withdraws a question whose job moved on, then asks about the next running download.
    func updateNameClash(_ jobs: [JobSnapshot]) {
        postponedNameClashes.formIntersection(jobs.filter { $0.nameClash != nil }.map(\.id))
        if let id = nameClashJobID, jobs.contains(where: { $0.id == id && $0.nameClash != nil }) {
            return
        }
        nameClashJobID = jobs.first {
            $0.state == .running && $0.nameClash != nil && !postponedNameClashes.contains($0.id)
        }?.id
    }

    func chooseName(_ id: UUID) {
        postponedNameClashes.remove(id)
        nameClashJobID = id
    }

    // nil leaves the question for later.
    func answerNameClash(_ choice: NameChoice?) async {
        guard let id = nameClashJobID else { return }
        nameClashJobID = nil
        guard let choice else {
            postponedNameClashes.insert(id)
            return
        }
        guard choice == .skip || hasDestination(id) else {
            postponedNameClashes.insert(id)
            alertCenter.enqueue(AlertItem(
                level: .problem, text: ErrorClass.destinationUnavailable.presentation.sentence, staysUntilClosed: true
            ))
            return
        }
        await engine.resolveNameClash(id, choice)
    }

    private func hasDestination(_ id: UUID) -> Bool {
        guard let folder = rowStore.rows.first(where: { $0.id == id })?.snapshot.destFolder else { return true }
        return FileManager.default.fileExists(atPath: folder.path)
    }
}
