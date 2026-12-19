# OneShot → Black Russia iOS port plan (1.107.0)

Target repository branch: `blackrussia-ios-v2`  
Target bundle: `com.blackhub.bronline_v1.107.0_und3fined`

## Source review

OneShot-BlackRussia is an Android/reVC C++ overlay and game-mod project. Its Android entry point, JNI service, EGL/ImGui backend, Dobby hooks, Android.mk/Application.mk, and ARM Android static libraries are not directly usable in an iOS app. Reuse only portable C++/math/UI logic where its license permits; replace Android and renderer integration with iOS-native code.

The target iOS bundle is a compiled ARM64 app, not the original game source. The main client is:
`Payload/BrBase.app/Frameworks/blackrussia-client.framework/blackrussia-client`

The existing `BRModMenu` files provide a UIKit menu and visual HUD, but the runtime snapshot provider is currently empty. Menu switches do not prove gameplay functionality.

## Port phases

1. **Build-safe foundation:** keep the existing UIKit menu and add a version-gated runtime adapter boundary. No hard-coded offsets or writes.
2. **Static binary audit:** record Mach-O architecture/load commands, symbols, Objective-C metadata, and relevant renderer/update/camera/player strings for this exact bundle. Keep raw findings separate from inferred ABI.
3. **Read-only runtime mapping:** identify safe, validated local-player and entity snapshot sources. Return empty snapshots if the version or pointer checks fail.
4. **Visual overlay:** connect entity snapshots to the existing HUD for labels/boxes/distance/health only after the data source is verified in a local test build.
5. **Test and package:** compile source with an iOS toolchain, validate app launch and overlay lifecycle, and publish logs/artifact. Never report success without build evidence.

## Platform substitutions

| OneShot / Android | iOS target |
|---|---|
| JNI / Android Service | Objective-C++ loader or Swift/ObjC bridge |
| EGL swap hook / ImGui OpenGL backend | Existing UIKit overlay first; renderer integration only after verified iOS graphics path |
| Android.mk / Application.mk | Xcode project or CMake toolchain for iOS |
| Android Dobby binary | Do not reuse Android archive; evaluate an iOS-compatible, legally permitted integration only if needed |
| Android ARM libraries | Rebuild from source for arm64-apple-ios; never link Android .a files |

## Current blocker

The client and game framework are compiled Mach-O binaries. Exported symbols and strings are clues, not complete source or stable undocumented APIs. Entity ESP needs trustworthy entity data plus world-to-screen projection. Guessing offsets, patching arbitrary memory, or claiming unsupported switches work would make the app unstable.

This port plan focuses on local visual/debug features and documented adapter work. It does not include anti-cheat bypass, server packet manipulation, account/economy tampering, or guaranteed multiplayer cheats.


## New audit pass (commit `b0725fe`)

The existing macOS binary-inspection workflow now runs `strings -a` against each Mach-O and adds a heuristic filtered list of player/entity/camera/render/update/network-related string leads to both `inventory.json` and `REPORT.md`. This is a static triage step to help identify likely runtime code paths; string hits are explicitly not treated as function signatures, offsets, or confirmed game APIs.

Next implementation gate: inspect the generated artifact for this exact build, manually verify candidates in disassembly/runtime, then connect only validated read-only snapshots to the existing HUD. No speculative memory offsets or blind patching.
