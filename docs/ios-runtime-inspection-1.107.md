# Black Russia iOS 1.107 runtime inspection

**Target branch:** `blackrussia-ios-v2`  
**Target app:** `com.blackhub.bronline`, iOS 1.107.0 / build 1163  
**Inspection workflow:** GitHub Actions run [50601551187](https://github.com/spideywva-spec/Rp/actions/runs/50601551187)  
**Artifact:** `black-russia-ios-1.107-runtime-inspection` (artifact ID 17356132005)  
**Source commit:** `0c5e5effc1ffc5f2b7e26115d693537c355bf9b9`

## Confirmed binary layout

- Main executable `BrBase` is ARM64 Mach-O.
- The app embeds `blackrussia-client.framework/blackrussia-client`, linked from the app via `@rpath/blackrussia-client.framework/blackrussia-client`.
- Framework exports were captured with `nm -gU`; load commands and linked libraries were captured with `otool`.
- Framework exports include callbacks such as `_SetOnNativeRenderCompleteCallback`, `_SetOnNativeRenderFailureCallback`, `_SetOnRequestPlayersCompletedCallback`, `_SetUpdateFlowSnapshotCallback`, and local-player metadata accessors `_getLocalPlayerId` / `_getLocalPlayerNickName`.
- Exported symbols and strings contain RakNet/reliability-layer and player-sync references, as well as GTA-style world/entity/vehicle terms in diagnostics.

## Current limitation

The symbol scan did **not** identify clearly exported, direct accessors for the local ped/entity pointer, camera state, or a World-to-Screen projection API. Absence from the exported symbol table does not mean the functions are absent; they may be internal, stripped, or reachable only through other interfaces. The broad string list is noisy and includes rendering/UI middleware and debug strings, so strings alone are not proof of a safe hook point.

## Next engineering steps

1. Inspect the framework's full symbol families and call sites around the exported callbacks; determine ABI/signatures from disassembly before writing hooks.
2. Compare the Android OneShot source against this iOS build's game version and architecture; Android 16.116.0/build 1611 and iOS 1.107.0/build 1163 are not version-identical.
3. Start with a non-invasive in-game overlay lifecycle and local/debug visualization. Do not claim ESP/aimbot/player manipulation is functional until data access, projection, runtime behavior, and an iOS build are verified.
4. Keep server-side cheating, anti-cheat bypass, and manipulation of other players out of scope.

## Evidence

The Actions artifact contains the complete package path inventory, app/framework Mach-O details, linked libraries, load commands, exported symbols, and filtered framework strings. This note summarizes the inspection; it is not a claim that a cheat runtime or IPA has been completed.
