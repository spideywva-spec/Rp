import XCTest
@testable import BlackRussiaCore

final class ServerProfileTests: XCTestCase {
    func testBundledProfileLoadsAndValidates() throws {
        let profile = try ServerProfileLoader.bundled()
        XCTAssertEqual(profile.profile, "custom")
        XCTAssertEqual(profile.port, 2789)
        XCTAssertEqual(profile.transport, .tcp)
        XCTAssertEqual(profile.gameEndpoint, "\(profile.host):\(profile.port)")
    }

    func testRejectsEndpointMismatch() {
        let profile = ServerProfile(
            profile: "custom",
            label: "Test",
            host: "example.test",
            port: 2789,
            transport: .tcp,
            gameEndpoint: "example.test:2790"
        )
        XCTAssertThrowsError(try profile.validate()) { error in
            guard let profileError = error as? ServerProfile.ProfileError,
                  case .endpointMismatch = profileError else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testRejectsInsecureCustomAPI() {
        let profile = ServerProfile(
            profile: "custom",
            label: "Test",
            host: "example.test",
            port: 2789,
            transport: .tcp,
            apiBaseUrl: URL(string: "http://example.test"),
            gameEndpoint: "example.test:2789"
        )
        XCTAssertThrowsError(try profile.validate())
    }
}
