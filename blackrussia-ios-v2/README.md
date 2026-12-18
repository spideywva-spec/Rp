# Black Russia iOS v2 — custom server port

## Target
- Host: `195.18.27.226`
- Port: `2789`
- Client: iOS Black Russia / BrBase-based app
- Goal: keep the existing UI and game engine; replace service discovery, login/session API, and game-server routing with the user's own backend.

## Current status
- `server-profile.json` stores the endpoint.
- GitHub Actions checks TCP reachability only.
- The native client is **not yet connected to this endpoint**.
- Latest probe returned `Connection refused`; no TCP listener was accepting connections at test time.

## Why an address change is not enough
The app uses separate official services for API/bootstrap, CDN/update delivery, and game traffic. A custom game endpoint alone cannot replace the official API login/session/list-server flow. The client must be changed at the native networking integration point and the custom server must implement the protocol expected by the client.

## Implementation sequence
1. Confirm the server process is listening on the configured port and identify its actual transport (TCP/UDP) and protocol.
2. Map the native client's API bootstrap/authentication/server-list calls and remove official API dependencies from the custom build.
3. Add a configurable custom API base URL and game endpoint, retaining the existing UI and engine.
4. Integrate the compatible game networking protocol; do not substitute a generic TCP socket test for a real login.
5. Build for iOS, then test login, server selection, connection, and gameplay against the custom server.

## Safety / compatibility
Do not hardcode official service credentials or reuse official account tokens. Keep CDN/update endpoints separate unless the user supplies compatible custom content hosting. Never report successful client connection based only on a successful socket probe.
