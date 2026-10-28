# playchess2earn

The PlayChess2Earn client: Flutter 3.44.2 / Dart 3.12, web first, feature-sliced
under `lib/src/features/`, with Riverpod, go_router, Freezed + auto_mappr and
slang. The Kotlin server lives in a **separate repository**,
[`playchess2earn-back`](https://github.com/playchess2earn-com/playchess2earn-back)
(default branch `main`, not `master`). `playchess2earn-web` is a dead 2024
experiment — ignore it.

This repository's GitHub name is `playchess2earn-front`; the working directory
is usually just `playchess2earn`. Trunk-based: commit straight to `master`, no
feature branches.

## Getting started

```bash
git clone git@github.com:playchess2earn-com/playchess2earn-front.git playchess2earn
cd playchess2earn
bash clean_setup.sh
cp .vscode/settings.json.example .vscode/settings.json   # set playchess2earn.lanHost
```

`clean_setup.sh` is safe to re-run. It initialises the `packages/dartchess`
submodule first — it is a path `dependency_overrides` entry, so `flutter pub
get` fails outright without it — then installs the pre-commit hook
(`git config core.hooksPath .githooks`, which no clone carries) and runs
gen_config, slang and build_runner. Generated code (`*.g.dart`,
`*.freezed.dart`, `*.auto_mappr.dart`, the slang output) is gitignored, so run
the last two again after any pull that touches `lib/`.

For HTTPS on a LAN device, run the **Generate LAN HTTPS certificate** task once
(or `dart run tool/gen_lan_cert.dart`): it writes `.certs/lan.pem` and
`.certs/lan-key.pem`, which the launch profiles expect and which are per
machine and never committed.

### Tests and the gates

```bash
flutter test
dart format --output=none --set-exit-if-changed lib test tool packages/pc2e_responsive packages/pc2e_ui_kit
tool/check_feature_boundaries.sh
```

The last two are exactly what `.githooks/pre-commit` runs — deterministic, about
six seconds, no model and no network. The format command is also CI's first
step, and nothing after it runs there. Never `git commit --no-verify`: it skips
the boundary check too.

### Where the rules are

- **[CLAUDE.md](CLAUDE.md)** — how to work in this repo: architecture, the traps
  that have each already cost a day, the cross-repo contract, the commit and
  Jira conventions. Read it before your first change; both developers' AI agents
  read it automatically at session start.
- **[.claude/skills/dart-style/SKILL.md](.claude/skills/dart-style/SKILL.md)** —
  the house formatting and structure rules, beyond what `dart format` can see.
- **[docs/game-rules.md](docs/game-rules.md)** — the client half of the
  game-rules contract. The server repo owns the wording and allocates new ids.

The `design/` mockups are not in git (79 MB) — ask the repository owner for the
bundle.

## Debug from a local network device

Use the VS Code launch configuration `PlayChess2Earn Dev Web (LAN)` to open
the development build on both this computer and another device on the same
network.

1. Start the local API and LiveKit services so that they listen on a LAN
   interface, not only on `127.0.0.1`.
2. In VS Code, run `PlayChess2Earn Dev Web (LAN)` and enter this computer's
   LAN IP address, for example `192.168.1.42`.
3. On another device, open `http://192.168.1.42:8090`, replacing the address
   with the value entered in VS Code.

The LAN profile passes the same host to the app for:

- API: `http://<LAN_IP>:8080`
- game websocket: `http://<LAN_IP>:8080/ws`
- LiveKit: `ws://<LAN_IP>:7880`

Allow inbound connections to ports `8090`, `8080`, and `7880` in the host
firewall when necessary. The backend must also allow the web origin
`http://<LAN_IP>:8090` for CORS and authentication redirects.

Browser camera access does not work from an insecure LAN HTTP origin. To test
video publishing on a phone or tablet:

1. Install `mkcert`.
2. Set `playchess2earn.lanHost` in `.vscode/settings.json` to a domain that
   the home router resolves to this computer, for example `pc2e.home`.
3. Install and trust the `mkcert` local CA on each test device.
4. Start the local HTTP API on port `8080` and LiveKit on port `7880`.
5. Run `PlayChess2Earn Dev Web (LAN HTTPS / camera)` and open
   `https://<LAN_HOST>:8090` on the device.

When the HTTPS launch configuration starts, it automatically regenerates its
certificate in `.certs/` for `playchess2earn.lanHost` and every current IPv4
network interface on this computer. This handles switching Wi-Fi networks or
receiving a new LAN IP. It also installs the local `mkcert` CA on the
development computer; test devices still need that CA installed and trusted
separately.

The `mkcert` CA directory is printed by `mkcert -CAROOT`. Use `rootCA.crt`
when importing the CA through a device certificate settings UI. Command-line
clients may not read that DER-encoded file or the device trust store; for
example, verify the app with the PEM file explicitly:

```bash
curl --cacert rootCA.pem https://<LAN_HOST>:8090
```

The HTTPS profile also starts an nginx TLS proxy for the insecure local
services:

- secure API and SockJS websocket: `https://<LAN_HOST>:8443` to
  `http://127.0.0.1:8080`
- secure LiveKit signaling: `wss://<LAN_HOST>:7882` to
  `ws://127.0.0.1:7880`

Allow inbound connections to ports `8090`, `8443`, and `7882` in the host
firewall when testing from another device.

## Web push

Web push is off unless the build carries the Firebase web credentials. Nothing
is committed — they are public client identifiers, but keeping them out of the
tree lets a deploy point at a different Firebase project without editing a
tracked file.

Take the values from the Firebase console (Project settings → your web app, and
Cloud Messaging → Web Push certificates for the VAPID key), then:

```sh
cp web/firebase-config.example.js web/firebase-config.js   # fill in the real values

flutter build web \
  --dart-define=FCM_WEB_API_KEY=... \
  --dart-define=FCM_WEB_APP_ID=... \
  --dart-define=FCM_WEB_MEASUREMENT_ID=... \
  --dart-define=FCM_VAPID_KEY=...
```

`web/firebase-config.js` feeds the service worker, which cannot read
`--dart-define`; the defines feed Dart. Both halves must carry the same values.

Leave them out and the app builds and runs normally with web push disabled —
`PushMessaging` skips registration rather than raising a permission prompt it
cannot honour. Android push is unaffected; its config is committed.
