# OneShot → Black Russia iOS 1.107.0: port investigation

## Verified source facts
- OneShot is a native Android NDK/reVC cheat project. Its build links Android-only `log`, `android`, EGL and GLES libraries, and bundles Dobby; the project README itself warns that offsets are stale and the source needs extensive updates.
- The client bundle referenced by the task is an extracted IPA app bundle, not game source. A native module can only be linked/injected if the target executable, load commands, graphics path, signing setup and relevant runtime symbols are confirmed from the actual package.
- Android EGL/GLES hook code is not a drop-in iOS renderer. iOS uses UIKit/Metal/OpenGL ES availability constraints, app signing and Mach-O dynamic library loading rules. A menu drawn on top of the game needs a proven render/input integration point, not a web mock.

## Current blocker
The repository contents available to this session did not expose a confirmed executable path / Mach-O bytes for the specified extracted app bundle through the GitHub file API. No binary offsets, class layouts, engine identity, render callbacks, or touch event routing have been verified. Do not invent offsets or claim runtime integration.

## Port status
- [x] Inspect public OneShot build metadata and README.
- [x] Identify Android-only NDK/EGL/GLES/log dependencies and Dobby hook dependency.
- [ ] Inspect exact 1.107.0 Mach-O executable and embedded frameworks on a macOS runner.
- [ ] Establish whether the target binary is encrypted and record ARM64 slices, linked frameworks, UUID and load commands.
- [ ] Identify graphics/input integration point from symbols/headers or authorized runtime instrumentation.
- [ ] Port ImGui renderer/input backend to a confirmed iOS graphics path.
- [ ] Adapt game-specific logic only after current binary structures and offsets are validated.
- [ ] Build, sign, install and device-test the modified IPA.

## Important
This repository does not yet contain a working cheat, an injected dylib, an Xcode integration target, or a tested IPA. The CI workflow added alongside this report is an inventory/diagnostic workflow only. It must not be interpreted as a successful port.

## Source
- OneShot: https://github.com/spideywva/OneShot-BlackRussia
- Target extracted bundle: https://github.com/spideywva-spec/Rp/tree/dropbox-bronline-import/extracted/com.blackhub.bronline_v1.107.0_und3fined
