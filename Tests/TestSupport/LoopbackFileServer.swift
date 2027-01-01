import Foundation
import Network

// Serves one folder on 127.0.0.1, so download tests never leave the machine.
public final class LoopbackFileServer: Sendable {
    public struct Unavailable: Error {}

    private let listener: NWListener
    public let baseURL: URL

    public init(folder: URL) async throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        let listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { connection in
            connection.start(queue: .global())
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, _ in
                Self.answer(connection, request: data, folder: folder)
            }
        }
        let states = AsyncStream<NWListener.State> { continuation in
            listener.stateUpdateHandler = { continuation.yield($0) }
        }
        listener.start(queue: .global())
        self.listener = listener
        for await state in states {
            if case .ready = state, let port = listener.port,
               let url = URL(string: "http://127.0.0.1:\(port.rawValue)")
            {
                baseURL = url
                return
            }
            if case .failed = state {
                break
            }
        }
        listener.cancel()
        throw Unavailable()
    }

    public func stop() {
        listener.cancel()
    }

    private static func answer(_ connection: NWConnection, request: Data?, folder: URL) {
        let words = String(bytes: request ?? Data(), encoding: .utf8)?.split(separator: " ") ?? []
        let name = words.count > 1 ? URL(fileURLWithPath: String(words[1])).lastPathComponent : ""
        let body = try? Data(contentsOf: folder.appendingPathComponent(name))
        let status = body == nil ? "404 Not Found" : "200 OK"
        let type = name.hasSuffix(".mpd") ? "application/dash+xml" : "video/mp4"
        var response = Data(
            ("HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nContent-Length: \(body?.count ?? 0)\r\n"
                + "Connection: close\r\n\r\n").utf8
        )
        if words.first != "HEAD" {
            response.append(body ?? Data())
        }
        connection.send(content: response, isComplete: true, completion: .contentProcessed { _ in
            connection.cancel()
        })
    }
}
