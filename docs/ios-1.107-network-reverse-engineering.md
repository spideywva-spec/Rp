# Black Russia iOS 1.107.0 Mach-O network inspection

Branch: `blackrussia-ios-v2`
Workflow run: [50603817035](https://github.com/spideywva-spec/Rp/actions/runs/50603817035) — success
Artifact: `black-russia-ios-1.107-deep-macho-re` (40 MiB, includes full demangled disassembly and symbol/string reports)
Artifact ID: 17357136702

## Confirmed binary details
- App executable: `BrBase.app/BrBase`, ARM64 Mach-O executable.
- Game library: `Frameworks/blackrussia-client.framework/blackrussia-client`, ARM64 Mach-O dynamic library.
- Framework links Apple's CFNetwork and SystemConfiguration as well as Foundation/UIKit, and has direct POSIX socket imports.

## Network/game symbols present in framework
- `RakPeer::Connect(char const*, unsigned short, char*, int)` at image offset `0x0e141d4`
- `RakClient::Connect(char const*, unsigned short, unsigned short, int, char const*)` at `0x0e0fb74`
- `RakClient::SendConnectionRequest`, `ProcessConnectionAttempts`, `ProcessNetworkPacket`, `HandleConnectionAcceptedPacket`, `HandleAuthPacket`, `GenerateAuthResponsePacket`
- `RakClientAuth::ComputeAuthHash` at `0x0e120f0`
- SocketLayer functions include `DomainNameToIP`, `CreateBoundSocket`, `SendTo`, `RecvFrom`.
- Game-side symbols/strings include `SelectServerModel`, `TryPlayServerAsync`, `EnterServer`, `ParseLoadResponse`, `ProcessCharactersResponse`, and `GameServerTargetChangedEvent`.

## Evidence-based network architecture inference
- The client contains a RakNet-derived UDP gameplay transport (socket layer, RakClient/RakPeer, packet processing, connection acceptance and auth response paths).
- The server-selection/auth UI also has HTTP request/response abstractions and a server-list parser. The server list and login/session bootstrap appear separate from the RakNet gameplay connection.
- No literal target `195.18.27.226:2789` was found in the filtered framework networking strings. The app binary does contain multiple Black Russia client API base URLs: `https://api.blackrussia.online/client/`, `https://api.black-russia.com/client/`, CBT variants (`api-cbt`, `api-cbt2`, `api-cbt3`), backup `api-backup111`, and stage endpoints. These indicate the HTTP bootstrap/server-list API is distinct from the raw gameplay server address. Server address likely comes from API response or runtime `ServerItem` data, not a simple embedded IP constant.

## What this does NOT prove
- No live connection was attempted from the iOS app to the user-provided host.
- A RakNet symbol alone does not prove the host speaks the exact game protocol/version, accepts the client auth/handshake, or provides required HTTP auth/server-list endpoints.
- Offsets above are Mach-O image offsets from this specific 1.107.0 ARM64 binary; they are not ASLR-adjusted runtime addresses and are not validated hook points.

## Next reverse-engineering targets
1. Trace `SelectServerModel::TryPlayServerAsync` / `EnterServer` and HTTP server-list parsing to find how host/port are passed into game networking.
2. Trace the game-side caller of `RakClient::Connect` and inspect auth/hash/RPC initialization.
3. Compare with a compatible private server implementation and test reachability/handshake in a controlled session before attempting endpoint override.

## Additional API endpoint strings
- Production client API candidates embedded in app strings: `https://api.blackrussia.online/client/` and `https://api.black-russia.com/client/`.
- Other environment bases: `api-cbt.blackrussia.online/client/`, `api-cbt2.blackrussia.online/client/`, `api-cbt3.blackrussia.online/client/`, `api-backup111.blackrussia.online/client/`, `stage-eu.blackrussia.online/client/`, `stage-ru.blackrussia.online/client/`.
- These are string-level evidence only; the specific active endpoint and request routes still need to be established by tracing request construction/runtime config.
