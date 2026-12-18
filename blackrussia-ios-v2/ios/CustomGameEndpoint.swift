import Foundation
import Network

/// Configurable endpoint for the custom Black Russia iOS build.
/// This is a transport/reachability layer only; it does not implement the
/// proprietary authentication, server-list, or gameplay wire protocol.
struct CustomGameEndpoint: Codable, Equatable {
    let host: String
    let port: UInt16
    let transport: Transport
    let apiBaseURL: URL?

    enum Transport: String, Codable {
        case tcp
        case udp
    }

    static let configured = CustomGameEndpoint(
        host: "195.18.27.226",
        port: 2789,
        transport: .tcp,
        apiBaseURL: nil
    )

    var nwEndpoint: NWEndpoint {
        .hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!)
    }

    func makeConnection(queue: DispatchQueue = .main) -> NWConnection {
        NWConnection(to: nwEndpoint, using: transport == .tcp ? .tcp : .udp)
    }
}

/// A small asynchronous connection check for the launcher's diagnostics.
/// Never treat .ready as successful game login; protocol handshake is separate.
final class EndpointProbe {
    private var connection: NWConnection?

    func check(
        endpoint: CustomGameEndpoint = .configured,
        timeout: TimeInterval = 8,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let conn = endpoint.makeConnection()
        connection = conn
        var finished = false

        func finish(_ result: Result<Void, Error>) {
            guard !finished else { return }
            finished = true
            conn.cancel()
            completion(result)
        }

        conn.stateUpdateHandler = { state in
            switch state {
            case .ready:
                finish(.success(()))
            case .failed(let error):
                finish(.failure(error))
            case .cancelled:
                break
            default:
                break
            }
        }
        conn.start(queue: .main)
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
            finish(.failure(ProbeError.timeout))
        }
    }

    enum ProbeError: LocalizedError {
        case timeout
        var errorDescription: String? { "Custom server connection timed out" }
    }
}
