import Foundation

// MARK: - The actor that owns file IO and the per-file failures

extension Persistence {
    actor Writer {
        private let dir: URL
        private let log: LogWriter
        private let saveFailed: Locked<(@Sendable (String) -> Void)?>
        private var lastWritten: [String: Data] = [:]
        private(set) var failures: [String: String] = [:]

        init(dir: URL, log: LogWriter, saveFailed: Locked<(@Sendable (String) -> Void)?>) {
            self.dir = dir
            self.log = log
            self.saveFailed = saveFailed
        }

        func write(_ value: some Encodable, to name: String) async -> Bool {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            do {
                let data = try encoder.encode(value)
                if data != lastWritten[name] || failures[name] != nil {
                    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    try data.write(to: dir.appendingPathComponent(name), options: .atomic)
                    lastWritten[name] = data
                }
            } catch {
                let isNew = failures[name] == nil
                let sentence = SaveFailureNotice.sentence(file: name, error: error)
                failures[name] = sentence
                await log.log(.persistenceWriteFailed(file: name, error: "\(error)"))
                if isNew {
                    saveFailed.read { $0 }?(sentence)
                }
                return false
            }
            if failures.removeValue(forKey: name) != nil {
                await log.log(.persistenceRecovered(file: name))
            }
            return true
        }
    }
}
