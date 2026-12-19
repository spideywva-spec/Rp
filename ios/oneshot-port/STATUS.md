# Port status — 2026-12-19

This is an investigation baseline, not a completed iOS cheat integration.

| Component | Status |
|---|---|
| OneShot source architecture | Android NDK / reVC / Dobby / ImGui identified |
| iOS target Mach-O analysis | Verified: BrBase is arm64 iOS executable, SDK 18.5; game client is embedded arm64 framework |
| ARM64 target confirmation | Verified: target is arm64; OneShot repo declares Android ARMv7 only and no ARM64 support |
| iOS render/input integration | Not established |
| Current game offsets | Unknown; source README confirms old offsets and outdated game version; no guessed offsets used |
| Native cheat module | Not implemented |
| Xcode integration | Not implemented |
| IPA repack/signing | Not implemented |
| Device runtime/menu/function tests | Not performed |

Next step: run **iOS OneShot port - package inspection** from GitHub Actions on branch `dropbox-bronline-import`, download its diagnostic artifact, and use actual Mach-O output to determine whether the app is a suitable native injection target.

## Verified blocker

The target package contains `Payload/BrBase.app/BrBase` (arm64 Mach-O) and `Frameworks/blackrussia-client.framework/blackrussia-client` (arm64). OneShot-BlackRussia source is an abandoned Android ARMv7/reVC cheat; its README explicitly warns that offsets are outdated, ARM64 is unsupported, functions crash and need rewriting for current game version. The iOS package inspection workflow succeeded and uploaded `black-russia-ios-1.107-mach-o-inspection`. This does not produce an integrated or usable cheat IPA. Next implementation must port/adapt source to arm64 iOS and resolve current client structures/functions before patching/signing; blindly compiling or injecting the Android `.so` is invalid.
