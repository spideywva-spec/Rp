# Black Russia iOS 1.107.0 — reverse-engineering notes

## Verified target
- App executable: `Payload/BrBase.app/BrBase`, Mach-O arm64.
- Game client: `Frameworks/blackrussia-client.framework/blackrussia-client`, Mach-O arm64 dylib.
- This is a native iOS client, not an Android APK or Unity IL2CPP package.
- OneShot's Android ARMv7 module cannot be loaded into this app: Android NDK/JNI entry points and legacy offsets are incompatible.

## Useful exported/retained client string clues
A local `strings` pass over the client framework revealed game-side types/events including:
- `LocalPlayerSpawnedEvent`
- `RemotePlayerSpawnedEvent`
- `RemotePlayerUnspawnedEvent`
- `OnPlayerWasHitByBullet`
- `CMapPlayersLayer`
- `CPlayerSelection`
- inventory/weapon view-model types such as `InventoryPlayerItemWeapon`, `InventoryWeaponSlotVM`
- UI/network model types under `Gui`, `CNetworkUiEvent`

These are naming clues only, not proven runtime hook addresses. They suggest the game client retains C++ symbols/type names and a native reverse-engineering route is more realistic than porting OneShot's old Android code verbatim.

## Current blocker
No validated memory layout, safe hook point, iOS injection/loading method, or game runtime test exists yet. A module scaffold alone would not be a functional cheat. Do not package a fake IPA or claim a feature works until it is built, signed, installed, and verified on-device.

## Next technical steps
1. Produce symbol/string inventory and Mach-O load-command report for the game dylib.
2. Identify app's permitted plugin/loading path (if any) and exact signing requirements.
3. Reverse engineer a harmless local-only HUD/menu entry first; then test a single read-only player-state feature before any gameplay modification.
4. Only after those pass, port features individually and package the IPA with a valid signing workflow.

## Automated scan
The macOS inspection workflow now inventories exported arm64 symbols, matching game-facing strings, app entitlements, and bundle metadata from embedded executable frameworks. The resulting artifact is diagnostic only; symbol matches are not proof of stable callable APIs.
