# Black Russia iOS repository instructions

## Goal
Work on the original Black Russia iOS app and its native networking integration in this repository. The original extracted app bundle is under:
`extracted/com.blackhub.bronline_v1.107.0_und3fined/Payload/BrBase.app`.

## Working rules
- Work on branch `blackrussia-ios-v2` unless the task explicitly names another branch.
- Inspect the existing project structure, build scripts, workflows, and current git history before editing.
- Make real, minimal, testable code changes. Do not merely write plans or claim work is complete.
- Preserve the original app bundle and its signing/bundle metadata unless the task explicitly requires changing them.
- Do not invent server addresses, ports, API responses, credentials, or protocol behavior. Keep user-configurable server settings separate from Black Russia production endpoints.
- Never print, commit, or expose credentials, tokens, private keys, CDN passwords, or other secrets. Redact them from logs and reports; recommend rotation if exposed.
- Treat `blackrussia-client.framework/blackrussia-client` as a compiled Mach-O binary. Do not pretend source files for compiled symbols such as RakClient exist unless they are actually present.
- Trace network configuration from the server-list/API response through the native transport to `RakClient::Connect` before changing connection behavior.
- Preserve RakNet/RakPeer protocol semantics, packet ordering, authentication, encryption, and callback lifetimes. Do not replace the original transport with a generic TCP socket.
- Do not modify unrelated projects or the Generals/Pawn/Android code in this repository.
- Prefer source-level changes over binary patching. Any binary modification must be justified, reproducible, and accompanied by validation.
- Add or update tests and CI checks for every meaningful change. Run available tests/builds and inspect complete logs.
- Do not report success unless the relevant build/test actually passed. Clearly report blockers and exact failing commands.
- Keep commits focused, with descriptive messages. Do not force-push or rewrite history.
- Update repository documentation with verified findings only.

## Expected completion report
Summarize changed files, behavior changed, tests/builds run and their actual results, unresolved risks, and the commit SHA.
