# playchess2earn

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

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
