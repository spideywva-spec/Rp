import Foundation

/// Small persistence layer for user-selected custom server settings.
public struct ServerProfileStore {
    private let defaults: UserDefaults
    private let storageKey: String

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = "blackrussia.custom-server-profile"
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() throws -> ServerProfile? {
        guard let data = defaults.data(forKey: storageKey) else { return nil }
        return try ServerProfileLoader.load(from: data)
    }

    public func save(_ profile: ServerProfile) throws {
        try profile.validate()
        let data = try JSONEncoder().encode(profile)
        defaults.set(data, forKey: storageKey)
    }

    public func clear() {
        defaults.removeObject(forKey: storageKey)
    }
}
