# Port status — 2026-12-19

This is an investigation baseline, not a completed iOS cheat integration.

| Component | Status |
|---|---|
| OneShot source architecture | Android NDK / reVC / Dobby / ImGui identified |
| iOS target Mach-O analysis | Pending macOS CI artifact |
| ARM64 target confirmation | Pending exact binary inspection |
| iOS render/input integration | Not established |
| Current game offsets | Unknown; no guessed offsets used |
| Native cheat module | Not implemented |
| Xcode integration | Not implemented |
| IPA repack/signing | Not implemented |
| Device runtime/menu/function tests | Not performed |

Next step: run **iOS OneShot port - package inspection** from GitHub Actions on branch `dropbox-bronline-import`, download its diagnostic artifact, and use actual Mach-O output to determine whether the app is a suitable native injection target.