import Foundation

/// The last known state of everything health is judged from; a nil check or tool report is not yet known.
public struct HealthInputs: Equatable, Sendable {
    public var isOnline = true
    public var hostRates: [RateHost: HostRateDisplayState] = [:]
    public var shield: ShieldStatus?
    public var tools: EnvironmentReport?
    public var canReplaceItself = true
    public var unsavedListFile: URL?

    public init() {}
}
