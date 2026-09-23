# Patrol E2E (web)

End-to-end tests that drive the real Flutter web client in Chromium with
[Patrol](https://patrol.leancode.co) against a throwaway backend booted from
the back repo's jar. The pilot's reasoning and exit criteria are on Confluence:
*Patrol E2E Research — Verdict and Pilot Plan*.

These tests live outside `test/`, so `flutter test` never runs them. They run
with `patrol test -d chrome`, nightly and on demand in
`.github/workflows/e2e-web.yml`.

## What runs

`web/first_game_test.dart`: white signs in, joins the free public game black
posted, plays e2e4, g1f3 and f1c4, resigns and sees the loss. Black is not in
this process. It is `e2e/black.js` in the back repo, a k6 script that posts the
game, answers each move over STOMP and waits for the resignation.

One `patrolTest` per file. Patrol's web runner reloads the whole debug bundle
for every test, and a second test in the same run is where
[leancodepl/patrol#3132](https://github.com/leancodepl/patrol/issues/3132)
(a hang between tests on bundles of 2,000+ modules, this app's size) shows up.

## Running it locally

You need Node.js (Playwright downloads Chromium into `~/.cache/ms-playwright`
on the first run, about 300 MB), Docker, Java 21, the back repo checked out
beside this one with its jar built (`./gradlew bootJar`), and the CLI:

```sh
dart pub global activate patrol_cli 4.8.0
```

The throwaway backend never touches the dev stack: its own Postgres and Redis
containers (`pc2e-e2e-*`), the backend on `:18080`, the web app on `:18090`.

```sh
cd ../playchess2earn-back
scripts/e2e-stack.sh up   # CORS lets in the web app's :18090
eval "$(scripts/e2e-accounts.sh)"
docker run --rm -i --network host -e HTTP_URL=http://localhost:18080 \
  -e E2E_BLACK -e E2E_WHITE_NICKNAME grafana/k6:1.8.1 run --quiet - < e2e/black.js &

cd ../playchess2earn
LANG=en_US.UTF-8 patrol test -d chrome -t patrol_test/web/first_game_test.dart \
  --dart-define-from-file=patrol_test/e2e.json \
  --dart-define=E2E_WHITE_EMAIL="${E2E_WHITE%%:*}" \
  --dart-define=E2E_PASSWORD="${E2E_WHITE#*:}" \
  --dart-define=E2E_BLACK_NICKNAME="$E2E_BLACK_NICKNAME" \
  --web-port 18090 --web-headless --web-workers 1 --web-locale en-US \
  --web-server-timeout 600 --web-viewport '{"width":1440,"height":900}'

wait   # black exits 0 once it has seen white resign
cd ../playchess2earn-back && scripts/e2e-stack.sh down
```

Drop `--web-headless` to watch the browser. `LANG` matters: without a UTF-8
locale Patrol's test discovery can report "Total: 0". For a video and trace of
a failure add `--web-video retain-on-failure --web-trace retain-on-failure` and
absolute `--web-results-dir` / `--web-report-dir`: Patrol runs Playwright from
its own package in the pub cache, so a relative directory ends up there.

`e2e.json` is the define file for this setup (the backend on `:18080`, flavor
`dev`, placeholder Google ids). It is tracked on purpose; the developer
`config.json` is git-ignored and points at the dev stack.

## Writing a test

- Build the app through `lib/bootstrap.dart`, never `main()`:
  `buildApp(createAppContainer(extraOverrides: e2eOverrides))`. Its doc comment
  lists what an E2E must and must not do.
- Drive controls by the keys in `lib/src/core/e2e_keys.dart`; add a key there
  (with a widget test that it is on its widget) rather than matching on text.
- Use `SettlePolicy.noSettle`. The lobby and the game page tick forever, so
  settling burns its whole timeout after every action and outlives short-lived
  prompts such as the resign confirmation.
- The second player is a k6 script in the back repo; Patrol drives one app.
