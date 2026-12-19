# iOS endpoint probe

`CustomGameEndpoint.swift` provides a native Network.framework connection probe for the configured custom endpoint. It supports TCP and UDP transport selection and an 8-second diagnostic timeout.

## Important
This is not a Black Russia protocol implementation. A successful Network.framework connection only proves the transport endpoint became reachable; it does not authenticate a player, fetch a server list, or enter the game.

## Integrating
Add this file to the iOS target and call `EndpointProbe.check()` from a diagnostics screen or connection flow. Keep official API/CDN calls disabled in a custom-server build only after a compatible custom API is implemented. Do not route login/session requests to the game socket.

## Current target
- Host: `195.18.27.226`
- Port: `2789`
- Configured transport: TCP
