import Foundation

/// JSON profile schema used by blackrussia-ios-v2/server-profile.json.
struct CustomServerProfile: Codable, Equatable {
    let profile: String
    let label: String
    let host: String
    let port: UInt16
    let transport: CustomGameEndpoint.Transport
    let apiBaseUrl: URL?
    let gameEndpoint: String
    let notes: String

    var apiBaseURL: URL? { apiBaseUrl }

    func validate() throws {
        guard profile == "custom" else { throw ProfileError.unsupportedProfile(profile) }
        guard !host.isEmpty, !host.contains("/") else { throw ProfileError.invalidHost }
        guard port > 0 else { throw ProfileError.invalidPort }
        if let apiBaseUrl, apiBaseUrl.scheme != "https" {
            throw ProfileError.apiMustUseHTTPS
        }
        let expected = "\(host):\(port)"
        guard gameEndpoint == expected else {
            throw ProfileError.endpointMismatch(expected: expected, actual: gameEndpoint)
        }
    }

    enum ProfileError: LocalizedError {
        case unsupportedProfile(String)
        case invalidHost
        case invalidPort
        case apiMustUseHTTPS
        case endpointMismatch(expected: String, actual: String)

        var errorDescription: String? {
            switch self {
            case .unsupportedProfile(let value): return "Unsupported server profile: \(value)"
            case .invalidHost: return "Server host is empty or malformed"
            case .invalidPort: return "Server port must be between 1 and 65535"
            case .apiMustUseHTTPS: return "Custom API base URL must use HTTPS"
            case .endpointMismatch(let expected, let actual):
                return "gameEndpoint must be \(expected), got \(actual)"
            }
        }
    }
}
