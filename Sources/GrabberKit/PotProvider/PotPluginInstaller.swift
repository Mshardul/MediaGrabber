import Foundation

public struct PotPluginInstaller: Sendable {
    private let pluginDestination: URL
    private let tools: ManagedTools
    private let isExecutable: @Sendable (URL) -> Bool
    private let fileExists: @Sendable (URL) -> Bool
    private let pluginStore: any PluginStoring
    private let onFailure: @Sendable (String) -> Void

    public init(
        pluginDestination: URL,
        tools: ManagedTools,
        isExecutable: @escaping @Sendable (URL) -> Bool,
        fileExists: @escaping @Sendable (URL) -> Bool,
        pluginStore: any PluginStoring,
        onFailure: @escaping @Sendable (String) -> Void = { _ in }
    ) {
        self.onFailure = onFailure
        self.pluginDestination = pluginDestination
        self.tools = tools
        self.isExecutable = isExecutable
        self.fileExists = fileExists
        self.pluginStore = pluginStore
    }

    public static func live(locations: AppLocations, log: LogWriter? = nil) -> PotPluginInstaller {
        PotPluginInstaller(
            pluginDestination: locations.pluginStore,
            tools: .live(),
            isExecutable: { FileManager.default.isExecutableFile(atPath: $0.path) },
            fileExists: { FileManager.default.fileExists(atPath: $0.path) },
            pluginStore: FoundationPluginStore(),
            onFailure: { error in
                Task { await log?.log(.pluginCopyFailed(error: error)) }
            }
        )
    }

    public func pluginDirs() -> [URL] {
        guard let source = pluginSource() else {
            return []
        }
        let dest = pluginDestination
        let target = dest.appendingPathComponent(source.lastPathComponent)
        do {
            try pluginStore.createDirectory(at: dest)
            try replaceIfDifferent(target, with: source)
        } catch {
            onFailure("\(error)")
        }
        guard pluginStore.fileExists(atPath: target.path) else {
            return []
        }
        return [dest]
    }

    private func replaceIfDifferent(_ target: URL, with source: URL) throws {
        if pluginStore.fileExists(atPath: target.path) {
            guard !pluginStore.contentsEqual(atPath: source.path, andPath: target.path) else { return }
            try pluginStore.removeItem(at: target)
        }
        try pluginStore.copyItem(at: source, to: target)
    }

    public func resolveServerLaunch(port: Int, host: String = "127.0.0.1") -> ProcessLaunch? {
        let node = tools.nodeURL
        guard isExecutable(node), let mainJS = nodeEntry(), pluginSource() != nil else { return nil }
        return ProcessLaunch(
            executableURL: node,
            arguments: [mainJS.path, "--host", host, "--port", "\(port)"]
        )
    }

    private func nodeEntry() -> URL? {
        existing(tools.shieldServer)
    }

    private func pluginSource() -> URL? {
        existing(tools.shieldPlugin)
    }

    private func existing(_ url: URL) -> URL? {
        fileExists(url) ? url : nil
    }
}
