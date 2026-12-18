import Foundation
import Network

/// Reachability only. A ready NWConnection is not a game-protocol handshake.
public final class EndpointProbe {
    public enum ProbeError: LocalizedError {
        case timeout

        public var errorDescription: String? {
            switch self {
            case .timeout: return "The server did not become reachable before the timeout."
            }
        }
    }

    private let queue = DispatchQueue(label: "blackrussia.endpoint-probe")
    private var connection: NWConnection?
    private let lock = NSLock()
    private var completed = false

    public init() {}

    public func check(
        profile: ServerProfile,
        timeout: TimeInterval = 8,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        do {
            try profile.validate()
        } catch {
            completion(.failure(error))
            return
        }

        let port = NWEndpoint.Port(rawValue: profile.port)!
        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(profile.host), port: port)
        let parameters: NWParameters
        switch profile.transport {
        case .tcp where profile.apiBaseUrl != nil:
            parameters = NWParameters(
                tls: NWProtocolTLS.Options(),
                tcp: NWProtocolTCP.Options()
            )
        case .tcp:
            parameters = .tcp
        case .udp:
            parameters = .udp
        }
        let connection = NWConnection(to: endpoint, using: parameters)

        lock.lock()
        completed = false
        self.connection?.cancel()
        self.connection = connection
        lock.unlock()

        let timeoutWork = DispatchWorkItem { [weak self, weak connection] in
            guard let self, let connection else { return }
            self.finish(.failure(ProbeError.timeout), connection: connection, completion: completion)
        }

        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self, let connection else { return }
            switch state {
            case .ready:
                self.finish(.success(()), connection: connection, completion: completion)
            case .failed(let error):
                self.finish(.failure(error), connection: connection, completion: completion)
            case .cancelled:
                break
            default:
                break
            }
        }

        queue.asyncAfter(deadline: .now() + max(0.1, timeout), execute: timeoutWork)
        connection.start(queue: queue)
    }

    private func finish(
        _ result: Result<Void, Error>,
        connection: NWConnection,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        lock.lock()
        guard !completed else {
            lock.unlock()
            return
        }
        completed = true
        lock.unlock()

        connection.stateUpdateHandler = nil
        connection.cancel()
        DispatchQueue.main.async { completion(result) }
    }

    deinit {
        connection?.cancel()
    }
}
