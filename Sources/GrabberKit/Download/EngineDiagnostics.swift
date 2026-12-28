public struct EngineDiagnostics: Sendable, Equatable {
    public let helperPort: Int?
    public let clientOrder: [String]
    public let lastClient: String?

    public init(helperPort: Int? = nil, clientOrder: [String] = [], lastClient: String? = nil) {
        self.helperPort = helperPort
        self.clientOrder = clientOrder
        self.lastClient = lastClient
    }
}
