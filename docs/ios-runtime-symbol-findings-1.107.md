# Black Russia iOS 1.107 runtime inspection — symbol/string findings

Date: 2026-12-20
Repository branch: `blackrussia-ios-v2`
Inspected artifact: GitHub Actions run 15, artifact `black-russia-ios-1.107-runtime-inspection`
Game module: `BlackRussia/BrBase.app/Frameworks/blackrussia-client.framework/blackrussia-client`

## Verified binary facts

- The iOS game framework exports a substantial set of C++ symbols (the workflow artifact contains the full `nm -gU` listing).
- The symbol table contains `CWorld` collision/world methods and `CEntity`-related functionality, plus RakNet reliability and peer-update symbols.
- The framework's strings refer to local-player and player-pool invariants, remote-player sync structures, entity world insertion/removal, vehicle/object/ped snapshots, and render-queue operations.
- Exported callback setters include `_SetOnNativeRenderCompleteCallback`, `_SetOnNativeRenderFailureCallback`, `_SetOnRequestPlayersCompletedCallback`, and `_SetOnSettingsJsonDataUpdateCallback`.
- Strings include diagnostics such as “No local player in list”, “Double local player in list”, “Invalid player sync data”, “Remote player OnFoot sync”, and “Remote player InCar sync”.

## What this establishes (and what it does not)

The binary contains meaningful game-world, player-sync, and rendering code. This is stronger evidence than the earlier package-only inspection and provides named targets for further reverse engineering.

It does **not** establish a safe callable ABI for the local-player object, player pool, camera, or render callback. A symbol name or diagnostic string alone is not enough to call an internal method, infer an object layout, or patch a function. No game-specific offset/signature should be treated as validated from this artifact alone.

## Next engineering work

1. Parse and demangle focused exported symbols around player pool, local player, entity/world, camera, and game update/render callbacks.
2. Check framework load commands and symbol addresses against the actual image base/ASLR model before any runtime address use.
3. Build a minimal iOS native overlay integration and confirm lifecycle/touch handling without changing game/network behavior.
4. Only after a verified, stable local data interface exists, consider a local/offline entity visualization/debug feature. Do not assume Android offsets or hook signatures transfer to this older iOS build.
5. Add runtime logs and a device-level smoke test; a successful archive/package inspection is not an IPA/runtime validation.

## Artifact

Run 15 succeeded:
https://github.com/spideywva-spec/Rp/actions/runs/50601551187

Artifact:
https://github.com/spideywva-spec/Rp/actions/runs/50601551187
