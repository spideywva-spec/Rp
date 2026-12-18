import Foundation
import XCTest
@testable import BlackRussiaCore

final class ServerProfileStoreTests: XCTestCase {
    func testSaveAndLoadRoundTrip() throws {
        let suite = "BlackRussiaCoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ServerProfileStore(defaults: defaults)
        let profile = ServerProfile(
            profile: "custom",
            label: "Local test server",
            host: "127.0.0.1",
            port: 2789,
            transport: .tcp,
            gameEndpoint: "127.0.0.1:2789",
            notes: "Unit test"
        )

        try store.save(profile)
        XCTAssertEqual(try store.load(), profile)
    }

    func testClearRemovesSavedProfile() throws {
        let suite = "BlackRussiaCoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ServerProfileStore(defaults: defaults)
        let profile = ServerProfile(
            profile: "custom",
            label: "Local test server",
            host: "127.0.0.1",
            port: 2789,
            transport: .tcp,
            gameEndpoint: "127.0.0.1:2789"
        )
        try store.save(profile)
        store.clear()
        XCTAssertNil(try store.load())
    }

    func testInvalidProfileIsNotPersisted() throws {
        let suite = "BlackRussiaCoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = ServerProfileStore(defaults: defaults)
        let invalid = ServerProfile(
            profile: "custom",
            label: "Bad endpoint",
            host: "127.0.0.1",
            port: 2789,
            transport: .tcp,
            gameEndpoint: "127.0.0.1:9999"
        )

        XCTAssertThrowsError(try store.save(invalid))
        XCTAssertNil(try store.load())
    }
}
