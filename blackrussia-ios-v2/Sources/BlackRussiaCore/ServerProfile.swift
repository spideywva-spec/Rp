import Foundation

public struct ServerProfile: Codable, Equatable, Sendable {
    public enum Transport: String, Codable, Sendable {
        case tcp
        case udp
    }

    public let profile: String
    public let label: String
    public let host: String
    public let port: UInt16
    public let transport: Transport
    public let apiBaseUrl: URL?
    public let endpoint: String
    public let notes: String

    public init(
        profile: String,
        label: String,
        host: String,
        port: UInt16,
        transport: Transport,
        apiBaseUrl: URL? = nil,
        endpoint: String,
        notes: String = ""
    ) {
        self.profile = profile
        self.label = label
        self.host = host
        self.port = port
        self.transport = transport
        self.apiBaseUrl = apiBaseUrl
        self.endpoint = endpoint
        self.notes = notes
    }

    public func validate() throws {
        guard profile == "custom" else { throw ProfileError.unsupportedProfile(profile) }
        guard !host.isEmpty,
              host.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              !host.contains("/"), !host.contains(":") || host.hasPrefix("[")
        else { throw ProfileError.invalidHost }
        guard port > 0 else { throw ProfileError.invalidPort }
        if let apiBaseUrl,
           apiBaseUrl.scheme?.lowercased() != "https" || apiBaseUrl.host?.isEmpty != false {
            throw ProfileError.apiMustUseHTTPS
        }
        let expected = "\(host):\(port)"
        guard endpoint == expected else {
            throw ProfileError.endpointMismatch(expected: expected, actual: endpoint)
        }
    }

    public enum ProfileError: Error, LocalizedError, Equatable {
        case unsupportedProfile(String)
        case invalidHost
        case invalidPort
        case apiMustUseHTTPS
        case endpointMismatch(expected: String, actual: String)

        public var errorDescription: String? {
            switch self {
            case .unsupportedProfile(let value): return "Unsupported server profile: \(value)"
            case .invalidHost: return "Server host is empty or malformed"
            case .invalidPort: return "Server port must be between 1 and 65535"
            case .apiMustUseHTTPS: return "Custom API base URL must use HTTPS"
            case .endpointMismatch(let expected, let actual):
                return "endpoint must be \(expected), got \(actual)"
            }
        }
    }
}

public enum ServerProfileLoader {
    public static func load(from data: Data) throws -> ServerProfile {
        let decoder = JSONDecoder()
        let profile = try decoder.decode(ServerProfile.self, from: data)
        try profile.validate()
        return profile
    }

    public static func bundled() throws -> ServerProfile {
        guard let url = Bundle.module.url(forResource: "server-profile", withExtension: "json") else {
            throw LoaderError.missingBundledProfile
        }
        return try load(from: Data(contentsOf: url))
    }

    public enum LoaderError: Error {
        case missingBundledProfile
    }
}
