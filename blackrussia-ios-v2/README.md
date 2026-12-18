# Black Russia iOS — editable reconstruction foundation

This directory is a clean-room Swift foundation for an iOS client investigation. It is **not recovered original source code** and does not yet reproduce the proprietary game engine or login/gameplay protocol.

## What is implemented

- Swift Package manifest targeting iOS 15+.
- Validated, Codable custom server/API profile with HTTPS-only custom API URL validation.
- Bundled server-profile.json resource.
- Network.framework TCP/UDP reachability probe.
- Drop-in SwiftUI EndpointDiagnosticsView for a host iOS app.
- Unit tests for profile loading, endpoint consistency, and API URL validation.
- GitHub Actions workflow that runs swift test on macOS 15.

## Build and test

From the repository root:

    swift test --package-path blackrussia-ios-v2

The package exports the BlackRussiaCore library. Add it as a local Swift package dependency to an Xcode iOS app and present EndpointDiagnosticsView() from the host app.

## Current technical boundary

The supplied BrBase.app is a compiled iOS application. Its original Swift/Objective-C/C++ source cannot be reconstructed automatically from the executable. The binary audit identified an arm64 iOS client with OpenGLES-linked components, but did not establish a complete engine source tree or protocol specification.

The endpoint probe only reports whether the configured transport becomes reachable. It does not authenticate, fetch a server list, establish a game session, or enter gameplay. Those require compatible server-side APIs and the native wire protocol.

## Next implementation milestones

1. Map the client bootstrap/authentication and server-discovery contracts from safe, non-secret binary metadata and server documentation.
2. Define protocol interfaces and mock-server tests before implementing any compatible custom backend.
3. Add a real iOS host app/Xcode project and integrate the client runtime only when its source and licensing permit.
4. Validate login, server selection, session setup, and gameplay separately; never infer success from a TCP probe.