# Black Russia iOS native cheat runtime status

## Target
- Bundle payload: `com.blackhub.bronline_v1.107.0_und3fined`
- Main executable: `Payload/BrBase.app/BrBase` (ARM64, 38.7 MB)
- Game client: `Payload/BrBase.app/Frameworks/blackrussia-client.framework/blackrussia-client` (ARM64, 30 MB)
- Overlay sources: `BRModMenu.mm`, `BRVisualHUD.mm`, `BRModLoader.mm`

## Honest current state
The UIKit menu/HUD is native and can display local UI elements. ESP requires a live entity snapshot provider; aim assist requires a camera/target/input integration. The current menu marks these as HOOK/DATA locked because the game runtime is not connected. A loader source alone is not embedded into the shipped app and does not make the menu appear in the original signed IPA.

## Required next reverse-engineering stage
1. Inspect ARM64 Mach-O load commands, exported/imported symbols, Objective-C metadata and strings from both binaries.
2. Identify the actual renderer/game loop and player/entity/camera data access paths for this exact app version.
3. Implement a version-gated, read-only runtime adapter first (local player + remote player positions, health, world-to-screen).
4. Wire ESP drawing to the adapter; verify with an in-game test and log output.
5. Add aim assist only after camera and input interfaces are understood. Do not use guessed offsets or claim features are working without device evidence.

## Safety / stability
Use app-version checks and fail closed when expected signatures/structures are absent. Avoid arbitrary memory writes, broad patching, or network/server manipulation. Multiplayer cheats may violate game rules and risk account bans.
