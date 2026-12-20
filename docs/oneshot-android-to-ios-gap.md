# Android OneShot source vs Black Russia iOS target

## Source confirmed from README

Repository: [mazerc0de/OneShot-BlackRussia](https://github.com/mazerc0de/OneShot-BlackRussia)  
Android source client: Black Russia 16.116.0 / build 1611, ARM64 C++.

The README describes:
- ESP: top-center lines, boxes, nicknames/skin IDs, animated skeleton, camera matrix heuristic for World-to-Screen.
- Local player options: HP pin/flags, stamina, fly, underwater walking, high/long jump.
- World time slider and freeze.
- RakNet outgoing-packet hooks.
- Runtime signature/pattern discovery for some offsets.
- Reporter/Sentry library replaced with a no-op stub.
- Aimbot, NoReload, Damager, Anti-AFK, BotMiner, GameSpeed, global long jump are explicitly listed as disabled/in-progress or v7a-only; vehicles/tuning are not ported.
- README says it was tested on BlueStacks Air ARM64, not iOS.

## iOS target evidence

Target in Rp: unpacked Black Russia iOS 1.107.0 / build 1163, ARM64. Main app embeds `blackrussia-client.framework`. Inspection run #15 completed successfully; see [Actions run](https://github.com/spideywva-spec/Rp/actions/runs/50601551187) and [inspection report](./ios-runtime-inspection-1.107.md).

## Porting gap

These are different platform builds and client versions. Android offsets, memory layouts, signature patterns, ELF load assumptions, JNI/Android loader behavior, ImGui backend, and RakNet hook placement cannot be copied as-is into an iOS Mach-O process. The Android README itself does not establish that all listed functions work in the iOS build.

A legitimate iOS implementation path should first establish a supported overlay/render lifecycle and stable local game-state access for an owned/offline test environment, then test a harmless local visualization. Do not use the Android reporter stub as an iOS anti-cheat bypass or transplant packet hooks to alter online play.
