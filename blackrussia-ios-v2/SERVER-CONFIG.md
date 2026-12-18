# Black Russia iOS server configuration

The bundled game-server target is configured in:

`Sources/BlackRussiaCore/Resources/server-profile.json`

Current user-supplied target:

- Host: `195.18.27.226`
- Port: `2789`
- Transport: `udp`

To change the default server, edit `host`, `port`, `transport`, and the matching `endpoint` value in that JSON file, then commit to `blackrussia-ios-v2`. The iOS build workflow runs on changes under `Sources/**` and packages a new build.

The HTTPS API base URL is a separate setting in `apiBaseUrl`; do not replace it with the game-server IP unless the API provider explicitly gives you a different API URL.

The app also allows local server overrides. Those are stored on the device and take priority over the bundled GitHub default until the user selects **Restore GitHub defaults**.

A successful UDP reachability probe is not proof of successful game login. The Black Russia authentication and gameplay protocol still need implementation.
