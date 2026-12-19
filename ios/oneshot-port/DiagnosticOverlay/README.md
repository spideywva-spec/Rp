# BRDiagnosticOverlay

A small UIKit diagnostic panel for an app that explicitly integrates this module.

## Scope

- Displays a local status label and static diagnostic notes.
- Exposes `setStatus(_:)` for a host app's own non-sensitive status.
- Does not read or write game memory, hook or inject into another process, patch a game binary, or inspect network traffic.

This is a buildable UI component, not a ready-made Black Russia modification.
The extracted app is unchanged and this module is not injected into it.

## Build

The repository workflow builds the Swift package for the generic iOS device
SDK with code signing disabled. A successful build verifies compilation only.
Installation and runtime integration require a separate host app and valid
signing/provisioning assets.


Build validation is tracked by the `iOS diagnostic overlay - arm64 build` GitHub Actions workflow.
