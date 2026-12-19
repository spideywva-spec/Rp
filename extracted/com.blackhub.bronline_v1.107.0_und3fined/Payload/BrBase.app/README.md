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

This build script does not modify `BrBase`, its signing metadata or any framework.
The generated dylib must be delivered to the app through the deployment method
that is authorized for the target installation, and must be loaded with
`DYLD_INSERT_LIBRARIES` or a signed app-level dependency.

## Runtime data boundary

`BRSetGameSnapshotProvider()` may supply live data through `BRGameSnapshot`.
Without a provider, the HUD shows only its own FPS measurement and `PING --`.
It never synthesizes player positions, HP, names, vehicles, items or ping.

The existing bundle contains no source-level engine hook for live entities.
The `RakClient` symbols confirm networking code, but do not expose stable
screen/world conversion or entity structures for a safe ABI. Actual ESP and aim
targeting require verified engine hooks from a matching game build.
