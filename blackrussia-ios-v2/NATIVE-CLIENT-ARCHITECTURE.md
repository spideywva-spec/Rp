# Black Russia iOS — native client findings

This note records static evidence from the supplied Black Russia 1.107.0 iOS bundle. Names below were observed in the arm64 Mach-O export tables or binary strings; they are not reconstructed source code and do not establish undocumented wire-protocol semantics.

## Confirmed application structure

- `BrBase` is the iOS application shell. Its exported Swift symbols include `BrBase.ViewController`, `BrBase.Settings`, and callbacks that connect the native app shell to the game runtime.
- `BrBase.ViewController` exports GLKView drawing/update methods, touch handlers, drawable binding, native settings callbacks, and player/UI callbacks. The bundle links OpenGLES and uses an `EAGLContext` / `GLKView` rendering path.
- `blackrussia-client.framework` is the main native client library. Its exports include RakNet-style `RakClient` and `RakPeer` classes, plus ENet C APIs.
- The native UI stack contains NoesisGUI symbols and XAML loading APIs. The binary string table includes many `BlackRussia.*` view-model and UI type names.
- Separate frameworks include `update-manager`, `EventReporter`, `bass`, `Lottie`, Firebase/Google measurement, Adjust, and Helpshift.

## Native networking symbols observed

Examples exported by `blackrussia-client.framework`:

- `RakClient::Connect`, `Disconnect`, `Send`, `Receive`, `Update`, `PingServer`
- `RakClient::RegisterAsRemoteProcedureCall`, `UnregisterAsRemoteProcedureCall`, `RPC`
- `RakClientAuth::ComputeAuthHash`
- `RakClient::GenerateAuthResponsePacket`, `HandleAuthPacket`
- `RakPeer::Send`, `SendTo`, `UpdateNetworkLoop`
- ENet exports such as `enet_host_create`, `enet_host_connect`, `enet_host_service`, `enet_peer_send`, and `enet_socket_send`

These symbols show that the native library contains RakNet/RakClient and ENet networking code. They do **not** reveal the correct live game-server port, packet identifiers, handshake sequence, encryption details, or the exact transport selected by every game mode. The Swift TCP/UDP probe in this project is only a generic connectivity diagnostic and is not a replacement for this native protocol stack.

## App-shell callbacks observed

The native library exposes callback registration points including:

- `SetOnJsonDataIncomingCallback`
- `SetOnRequestPlayersCompletedCallback`
- `SetOnSettingsJsonDataUpdateCallback`
- `SetOnNativeRenderCompleteCallback`
- `SetOnNativeRenderFailureCallback`
- `SetCloseAllGuiCallback`
- `SetQuitGameCallback`

The app shell also exports methods with names such as `onJsonDataIncoming`, `onRequestPlayersCompleted`, `nativeSettingsChanged`, `getPlayerId`, and `getLocalPlayerNick`. Exact ABI signatures and ownership/lifetime rules must be recovered before binding these into a new Swift/C++ application.

## API host strings observed

The binary contains these client API base URLs:

- Production: `https://api.blackrussia.online/client/`
- Backup: `https://api-backup111.blackrussia.online/client/`
- CBT: `https://api-cbt.blackrussia.online/client/`, `https://api-cbt2.blackrussia.online/client/`, `https://api-cbt3.blackrussia.online/client/`
- Staging: `https://stage-eu.blackrussia.online/client/`, `https://stage-ru.blackrussia.online/client/`

Other observed service hosts include `blackrussia.online`, `appstore.blackhub.team`, `pay.blackhub.team`, `rsv.br-dl.com`, `dl.black-sys.com`, and Helpshift endpoints. These are string-table observations, not a promise that each service is currently active or intended for direct client use.

The bundled default profile now points its API URL at the observed production API origin. Its host/port check only verifies the HTTPS server's TCP reachability; it does not perform API authentication or discover gameplay servers.

## Reconstruction plan

1. Preserve the native app-shell/runtime boundary in a documented Swift/C++ bridge instead of guessing callback signatures.
2. Inspect the native connection and RPC implementation at symbol/disassembly level to establish the actual transport, handshake, and packet layouts.
3. Map the official API's documented request/response contract before implementing login or server discovery.
4. Implement each state transition behind tests and a mock server. Never log or commit access tokens, refresh tokens, CDN credentials, or user credentials.
5. Only claim gameplay support after a real session can authenticate, select a server, connect, and enter a test environment.

## Important limitation

The original project source, build system, and third-party licenses are not contained in the compiled `.app`. This repository is a clean-room reconstruction. Static binary analysis can guide compatible interfaces, but cannot automatically restore the original source.
