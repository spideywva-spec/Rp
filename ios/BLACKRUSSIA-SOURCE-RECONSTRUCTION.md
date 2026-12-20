# Black Russia iOS — source reconstruction notes

Scope: `extracted/com.blackhub.bronline_v1.107.0_und3fined/Payload/BrBase.app` on branch `blackrussia-ios-v2`.

## What is in this folder

The extracted IPA provides a built app bundle (Mach-O executable, compiled frameworks, resources and metadata), not the original Xcode project or full source tree. This branch keeps the original bundle intact and adds reproducible binary inspection.

## Run the inspection

GitHub Actions workflow **Inspect Black Russia iOS binaries** can be started manually, or runs when this app-bundle path changes. It uses macOS tools (`file`, `otool -L`, `nm`, `strings`) and uploads:
- `REPORT.md`: readable summary
- `inventory.json`: bundle metadata, per-file sizes, executable SHA-256, dependency/symbol dumps and filtered strings

Artifact retention: 14 days.

## What can and cannot be recovered

- Resources, plist settings, linked frameworks, Mach-O architecture/dependencies and exposed symbol/string information can be inventoried.
- Some Swift/Objective-C interfaces may be inferred from metadata, symbols or runtime behavior; this is not equivalent to recovering original source.
- The vendor game engine and compiled native code cannot be converted back into the exact maintainable source/Xcode project (comments, original names and structure are lost).
- Rebuilding the game client or changing its online protocol requires original source/SDK/protocol documentation, or a separately implemented compatible client.
- `server-profile.json` / endpoint probes only store/check a host and port; they do not implement the Black Russia authentication, session, game protocol or world synchronization.

## Custom server status

Target configured in this repo: `195.18.27.226:2789`. Do not consider it integrated into the game client until a documented protocol handshake and in-game session are demonstrated. A TCP test alone is not proof.
