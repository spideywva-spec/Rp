# Native BR overlay

The native overlay in `BRModMenu/` is Objective-C++ and UIKit. It does not use
HTML, CSS, JavaScript, or a web view.

## Files

- `BRModMenu.mm`: floating button, draggable panel, Player/Visual/Tools tabs,
  switches and native sliders.
- `BRVisualHUD.mm`: click-through crosshair, FOV circle, FPS, ping and provider-
  backed ESP/skeleton rendering.
- `BRRuntime.h`: C ABI for a gameplay snapshot provider.
- `BRSettings.h`: shared persisted menu settings.
- `BRModLoader.mm`: loader constructor and app-launch notification entry point.
- `build_dylib.sh`: macOS/Xcode arm64 iOS dylib build script.

## Build

Run on macOS 15 or later with Xcode and iOS 15 SDK:

```sh
chmod +x BRModMenu/build_dylib.sh
BRModMenu/build_dylib.sh
```

The output is `BRModMenu/build/BRModMenu.dylib`.

## IPA integration

The repository's `Package Black Russia iOS IPA` workflow compiles the native
dylib, embeds it in `BrBase.app/Frameworks`, and adds an `LC_LOAD_DYLIB` entry to
the app executable. The loader constructor installs the floating menu after the
app's UI becomes active. The workflow checks the arm64 binary and verifies that
the load command points to the embedded dylib. The load-command tool refuses
encrypted executables or binaries without sufficient zero-filled header padding.

The generated `BlackRussia-iOS-v1.107.0-Overlay-Unsigned.ipa` is deliberately
unsigned because changing the app executable invalidates its original signature.
It must be re-signed with a valid iOS signing certificate/profile before it can
be installed. The CI package is not itself an installable signed app.

## Runtime data boundary

`BRSetGameSnapshotProvider()` may supply live data through `BRGameSnapshot`.
Without a provider, the HUD shows only its own FPS measurement, crosshair/FOV
and `PING --`. It never synthesizes player positions, HP, names, vehicles, items
or ping.

The existing bundle contains no source-level engine hook for live entities.
The `RakClient` symbols confirm networking code, but do not expose stable
screen/world conversion or entity structures for a safe ABI. Actual ESP and aim
targeting require verified engine hooks from a matching game build.
