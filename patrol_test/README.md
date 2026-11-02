# Patrol E2E (web)

End-to-end tests that drive the real Flutter web client in Chromium with
[Patrol](https://patrol.leancode.co) against a throwaway backend booted from
the back repo's jar. The pilot's reasoning and exit criteria are on Confluence:
*Patrol E2E Research — Verdict and Pilot Plan*.

These tests live outside `test/`, so `flutter test` never runs them. They run
with `patrol test -d chrome` through `tool/e2e_web.sh`, locally and on a
schedule in the `e2e-web` job of `.gitlab-ci.yml`, which runs every file under
`web/`.

## What is here

- `web/*_test.dart`: the tests, one `patrolTest` per file. CI picks up every
  file in this folder; there is nothing to register.
- `web/first_game_test.dart`: white signs in, joins the free public game black
  posted, plays e2e4, g1f3 and f1c4, resigns and sees the loss. Black is not
  in this process. It is `e2e/black.js` in the back repo, a k6 script that
  posts the game, answers each move over STOMP and waits for the resignation.
- `web/rematch_test.dart`: the first game, then two more rounds on the same
  board — the user offers a rematch from the result card and the opponent
  accepts; every rematch swaps the colours (EG-501), so in round 2 the user
  has black, the board turns, the opponent opens and resigns; the opponent
  offers the next rematch and the user accepts it from the card, white again,
  and resigns round 3. The card's score, the user's own wins first, runs
  0 – 1, 1 – 1, 1 – 2, and every round opens on a fresh board (EG-443).
- `web/takeback_test.dart`: after 1.e4 e5 white plays 2.Nf3, asks for it
  back and black grants it; the board is back after e5 with no abort on
  offer, white plays 2.d4 instead, offers a draw and resigns over the
  standing offer.
- `web/crazyhouse_test.dart`: a crazyhouse game (EG-464). After 1.e4 d5
  2.exd5 Qxd5 each hand holds a pawn; white drags its pawn from the hand onto
  e3, black drops its own on e4, both hands are empty again and black
  resigns.
- `web/game_phone_test.dart`: the game screen at a phone's width (EG-565),
  every action from the phone layout's own controls. The recording chip says
  Off, the head-to-head opens from the opponent's strip, a draw goes out from
  the "…" menu, the resignation from the phase button; with the result card
  closed, the rematch comes from the info bar, and round 2 is won as black.
- `web/game_tablet_test.dart`: the game screen at a tablet's width (EG-565).
  The info bar seats black, the opponent, left of white; the moves fold into
  one row that Expand and Collapse open and fold; the resignation comes from
  the folded row, and the info bar offers a rematch once the card is closed.
- `web/sponsor_page_test.dart`: a brand's public page as a visitor meets it
  (EG-553…557). White finds the brand from the tournaments schedule by the
  band over its events. The page claims "Official partner", names the person
  behind the brand with their role, and shows the past event with its winner
  and a pool grouped by thousands, but offers no "Create tournament". White
  copies the promo code, and "Message" opens a conversation with the person.
- `web/sponsor_member_test.dart`: the same page for a finance member of the
  brand. The visit and the promo-code copy show up as 1 and 1 on the brand's
  dashboard, and "Create tournament" opens the brand's launch flow.
- `web/withdraw_test.dart`: a withdrawal from the form to the chain
  (EG-584…589). The form's three cells hold the seeded $300, a wrong address
  is called wrong while it is typed and the error goes once it is fixed, $250
  is past the $100 no-KYC allowance and $60 within it. The $60 request is
  first in the payout queue; its screen cancels it for free and the header's
  balance is whole again. A second $60 is approved by the admin over HTTP and
  goes out on the stand's chain: the screen follows it to Completed with the
  hash and the total time, the destination's USDT grows by the $59 left after
  the fee, and the history reads "Credited" and "Cancelled by you".
- `web/kyc_test.dart`: a withdrawal that waits for the identity check
  (EG-583, EG-587, EG-590). $250 is filed to wait and lands on the
  verification page, rejected: the reviewer's reason, the accepted selfie
  fixed, "Upload a new photo" on the ID alone. A new ID goes up through the
  file chooser, the draft carries the selfie over and names the $250 waiting,
  and once submitted both photos are listed under their own names. The admin
  approves over HTTP, the page turns verified by itself, and "Continue
  withdrawal" opens the $250 released and first in the payout queue.
- `web/sponsor_missions_test.dart` (`missions`): the live missions card on the
  running arena follows a puzzle solved over HTTP (streak 1/2, a Claim), the
  reward lands in the header balance, the fund meter counts down, the past
  event's card carries the payout line, and "Name in media" is allowed.
- `web/sponsor_team_test.dart` (`owner`): the brand's team card (billing
  member, role change, remove, add by nickname) and the statement's launch
  hold paid by the billing member; the quiz blocker reads first.
- `web/sponsor_campaign_test.dart` (`campaign`): the draft Series campaign's
  five checks, Add events with the youth event dimmed, the package floor held
  until the boost reaches it, Launch, Live with its end date, and "+ New event".
- `web/sponsor_admin_test.dart` (`admin`): an administrator verifies the
  waiting brand and approves the quiz from the sponsor review; the lists empty
  and the quiz campaign loses QUIZ_NOT_REVIEWED.
- `web/sponsor_packages_test.dart` (`packages`): signed out, Series "Start
  now" on /sponsors → sign-in → `/brand?package=series` → register a brand →
  the campaign dialog with the Series chip → "Series Partner · 30 days".
- `support/sponsor.dart`: the seed's defines, `requireSponsor`,
  `openSponsorPage` (schedule → brand band → page), `tapOnScreen`,
  `showOnScreen`, `copyPromoCode`, and `whiteGet`/`whitePost` (white's signed-in
  HTTP, through wallet.dart's `apiGet`/`apiPost`).
- `support/finders.dart`: `textUnder`, `goldButton`, `isGoldEnabled`,
  `waitGone`, `pressGold` and `groupedMoney`, shared by the sponsor files.
- `support/wallet.dart`: the wallet seed's defines, `requireWallet`, and the
  other side of a withdrawal over HTTP — `signInAs`, `approveWithdrawal` and
  `pendingKycId` + `approveKyc` as the admin, `whiteWithdrawals`, and
  `usdtBalanceOf`, which reads a wallet's USDT straight from the stand's chain;
  and for the screens, `withdrawalChip` (the withdrawal screen's verdict) and
  `waitForWithdrawButton` (what the form's primary button reads).
- `support/fixtures.dart`: `retakePhoto`, the 480 × 480 JPEG a KYC test
  uploads, and its file name `retakePhotoName`.
- `support/board.dart`: the board — `waitForBoard`, `waitForPlacement`,
  `playMove`, `squareCentre` — and a crazyhouse hand's `handCount`,
  `waitForHand` and `playDrop` (a drag from the hand onto a square).
- `support/session.dart`: the defines, `signInAsWhite`, `joinBlacksGame`,
  `resign`, `waitForResult` (the headline and the series score) and
  `waitForResultToGo`.
- `support/real_app.dart`: `runRealApp`, which starts the app as `main()` does.
- `support/board.dart`: the game page's board — wait for it, play a move by
  tapping two squares, wait for a position.
- `support/waits.dart`: `logStep` and `waitUntil`.
- `support/viewport.dart`: `usePhoneWindow` (390 px) and `useTabletWindow`
  (1000 px) resize the browser window mid-test — the app zooms by 1.2, so an
  820 px tablet is still the phone tier — plus `tapInView`, which scrolls a
  control into view before tapping, `enterTextInView`, the same for typing,
  and `pressEscape`.
- `e2e.json`: the define file for the throwaway backend.

One `patrolTest` per file. Patrol's web runner reloads the whole debug bundle
for every test, and a second test in the same run is where
[leancodepl/patrol#3132](https://github.com/leancodepl/patrol/issues/3132)
(a hang between tests on bundles of 2,000+ modules, this app's size) shows up.

## Running it locally

You need Node.js (Playwright downloads Chromium into `~/.cache/ms-playwright`
on the first run, about 300 MB), Docker, Java 21, the back repo checked out
beside this one with its jar built (`./gradlew bootJar`, or `--build` below),
and the CLI:

```sh
dart pub global activate patrol_cli 4.8.0
```

Then one command runs the whole cycle — a fresh throwaway backend, the two
players, black if the test plays against it, the test, black's verdict — and
tears the stack down again:

```sh
tool/e2e_web.sh                               # the first game, headless; about a minute
tool/e2e_web.sh -t patrol_test/web/x_test.dart   # another file
tool/e2e_web.sh --all                         # every file, each on a fresh stack
tool/e2e_web.sh --headed                      # watch the browser
tool/e2e_web.sh --build                       # rebuild the backend jar first
tool/e2e_web.sh --keep                        # leave the stack up to poke at afterwards
tool/e2e_web.sh --no-black                    # never start black (--black: always)
tool/e2e_web.sh -v                            # all of Patrol's output, not just the steps
```

It prints the test's steps and black's moves, ends with PASSED or FAILED and
the time each part took, and exits 0 only when the test passed (and black saw
its game through, where it played). `--all` ends with a table of the files.
Everything a run writes goes to `build/e2e/<time>/` (`patrol.log`,
`black.log`, the backend's `app.log`, and on a failure the video, trace and
Playwright report under `test-results/`). It warns when the jar is older than
the back repo's sources, and when memory is low enough for an OOM killer to
stop the backend mid-run. `BACK_DIR` points it at a back repo elsewhere;
anything after `--` goes to `patrol test`; `--help` lists the rest.

### By hand

What the script does, step by step, for when you want to hold one part:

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

A new file in `web/`, named `*_test.dart`, holding one `patrolTest`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

import '../support/real_app.dart';
import '../support/waits.dart';

const _email = String.fromEnvironment('E2E_WHITE_EMAIL');
const _password = String.fromEnvironment('E2E_PASSWORD');

void main() {
  patrolTest(
    'a signed-in player lands on the lobby',
    config: const PatrolTesterConfig(
      settlePolicy: .noSettle,
      existsTimeout: Duration(seconds: 60),
      visibleTimeout: Duration(seconds: 60),
    ),
    timeout: const Timeout(Duration(minutes: 10)),
    ($) async {
      await runRealApp($, () async {
        logStep('signing in');
        await $(E2eKeys.signInEntry).tap();
        await $(E2eKeys.signInEmail).enterText(_email);
        await $(E2eKeys.signInPassword).enterText(_password);
        await $(E2eKeys.signInSubmit).tap();
        // …
      });
    },
  );
}
```

Run it with `tool/e2e_web.sh -t patrol_test/web/<file>` (add `--headed` to
watch). CI runs it from the next scheduled `e2e-web` run on.

- **Start the app with `runRealApp`, never `main()`.** It builds the app
  through `lib/bootstrap.dart` and gives uncaught errors the verdict `main()`'s
  guard gives: a request cancelled because its provider went away is dropped,
  as in production; anything the guard would report fails the test.
- **`SettlePolicy.noSettle`, always.** The lobby and the game page tick
  forever, so settling burns its whole timeout after every action and outlives
  short-lived prompts such as the resign confirmation. Wait for the thing you
  need instead: `waitUntilVisible` / `waitUntilExists` for a widget,
  `waitUntil` for a state, `waitForPlacement` for a position.
- **One `patrolTest` per file.** A second test in the same run is where
  leancodepl/patrol#3132 hangs.
- **Find controls by key.** The keys live in `lib/src/core/e2e_keys.dart`;
  add one there, put it on its widget, and add a widget test that it is there.
  Check text through the translations (`AppLocale.en.buildSync()`), not a
  literal.
- **Moves are two taps.** `playMove($, 'e2', 'e4')` taps the squares from
  whichever side the board is turned to; `waitForBoard($)` waits until the
  board is up and takes moves.
- **Black, if the test plays against someone.** Put this line first in the
  file, naming the scenario black plays:

  ```dart
  // e2e-needs: black rematch
  ```

  The script then starts `e2e/black.js` with `E2E_SCENARIO=rematch` and the
  run passes only if black saw its game through. Black posts a free public
  game as black and plays one of its scenarios: `first-game` (the default
  when the marker names none — e2e4/g1f3/f1c4 answered with e7e5/b8c6/g8f6,
  then white resigns), `rematch` (three rounds, see `web/rematch_test.dart`),
  `takeback` (a takeback granted, a draw offer left standing, see
  `web/takeback_test.dart`), `phone` (a standing draw offer, a rematch from
  the info bar and a round won as black, see `web/game_phone_test.dart`) or
  `crazyhouse` (a drop each, see `web/crazyhouse_test.dart`). Another scenario is a new step list in
  `black.js`, in the back repo; its header describes them all.
- **A brand, if the test visits one.** Put this line first instead:

  ```dart
  // e2e-needs: sponsor member
  ```

  The role is `visitor` (the default), `member`, `owner`, `campaign`,
  `missions`, `admin` or `packages`; any other word stops the run before the
  stack boots. `owner`, `campaign` and `missions` also boot with
  `E2E_MONEY_ENFORCE` and `E2E_SPONSOR_ENFORCE`. The script then runs the back
  repo's `scripts/e2e-sponsor.sh` with the role, after the players exist. That seeds a verified
  brand with black as the person behind it (named, open to messages), a promo
  code, a live arena, an upcoming sponsored event two hours out and a past event white
  won. With `member`, white is also a finance member. The seed's
  `E2E_SPONSOR_*` values and `E2E_WHITE_NICKNAME` reach the test as
  `--dart-define`s (`support/sponsor.dart` reads them). Black does not run for
  these files. The schedule opens on today, so a sponsor test started in the
  last two hours before midnight finds no band: `openSponsorPage` then logs it
  and opens the brand page by address (the band step is skipped from 22:00).
- **A file that needs a Tribunal verdict** starts with:

  ```dart
  // e2e-needs: fairplay accused
  ```

  or

  ```dart
  // e2e-needs: fairplay victim
  ```

  or

  ```dart
  // e2e-needs: fairplay moderator
  ```

  or

  ```dart
  // e2e-needs: fairplay panelist
  ```

  For these files the backend boots with money enforced (`E2E_MONEY_ENFORCE=true`).
  Once the players exist, the script runs the back repo's `scripts/e2e-fairplay.sh`:

  1. It funds both players and plays a real $10 round between them in k6.
  2. It opens an engine-assistance case about that round.
  3. A real moderator's vote passes the guilty verdict: lock, clawback, refund.

  With `accused`, white is the one convicted. White lands on the lockout and
  files the appeal; the test casts the fresh panel's votes itself
  (`panelVotes` in `support/fairplay.dart`). With `victim`, white is the one
  refunded, and the seed has already had black appeal and a fresh panel
  overturn the verdict. With `moderator` the players are beside the point: the
  test signs in as `e2eMod1`, the reviewer whose fifth vote passed the sentence,
  and reads what the verdict's fine paid them (EG-667). The other four seats on
  the case are reviewer names that belong to no account, so the whole fine is
  theirs — the seed prints the figure (`E2E_FAIRPLAY_MOD_FEE`) rather than the
  test computing it, and refuses to seed at all if the fine collected nothing.
  With `panelist` the seed goes one step further than `accused` and stops: the
  convicted player files the appeal over the API and **nobody votes on it**, so
  its four seats are still open. The test signs in as one of them
  (`E2E_FAIRPLAY_PANEL`'s first address) and reads the re-hearing line and the
  appellant's statement — which the server sends to a seated reviewer and to
  nobody else, so this is the one place that gate can be driven (EG-670). Match
  `E2E_FAIRPLAY_STATEMENT` on its first clause: a `--dart-define` value does not
  survive commas through the web toolchain.

  The seed's `E2E_FAIRPLAY_*` values reach the test as `--dart-define`s
  (`support/fairplay.dart` reads them). Black does not run for these files.
- **A file that moves money out of the wallet** starts with:

  ```dart
  // e2e-needs: wallet withdraw
  ```

  or

  ```dart
  // e2e-needs: wallet kyc
  ```

  For these files the backend boots on a chain of its own
  (`E2E_CHAIN=anvil`): an Anvil on `127.0.0.1:18545` with the mock USDT and
  USDC, ETH withdrawals on it at one confirmation with a 2 s sender tick,
  nothing auto-approved, no e-mailed code (`POST /wallet/withdrawal-code`
  answers 404, so a summary carries no code field and `expectNoCodeField`
  fails the test if one appears), the no-KYC allowance enforced at $100, the
  payout-hold sweep hourly (so only the approval's listener releases a
  withdrawal waiting for the check), and the KYC photos kept in a local
  directory. The dev stack's chain on `:8545` is never touched. Once the
  players exist, the script runs the back repo's `scripts/e2e-wallet.sh` with
  the marker's word, `withdraw` (the default) or `kyc`; any other word stops
  the run before anything boots:

  1. White gets $300 and black the `ADMIN` role, so the test can approve what
     white asks for (`approveWithdrawal`, `pendingKycId` + `approveKyc` in
     `support/wallet.dart`, signed in as black over HTTP).
  2. With `withdraw`, white has no KYC at all.
  3. With `kyc`, white has been through a verification that failed: the ID
     photo (`passport-front.jpg`) was rejected with a reason, the selfie
     (`selfie.jpg`) accepted.

  The seed's `E2E_WALLET_*` values reach the test as `--dart-define`s
  (`support/wallet.dart` reads them). Black does not run for these files. A
  payout is broadcast for real: `usdtBalanceOf` reads the destination's USDT
  on the chain, the way a player would check their own wallet.

  A photo goes into a KYC tile through the browser's own file chooser, the
  one `file_picker` opens: start `$.platform.web.uploadFile(files: …)`, which
  waits for the chooser, click the tile's button with
  `$.platform.web.tap(WebSelector(role: 'button', text: …))`, then await the
  upload. Playwright answers the chooser with the file, and the upload from
  there on is the app's own. The click has to be Playwright's: Chromium opens
  a file chooser only within about five seconds of real input ("File chooser
  dialog can only be shown with a user activation"), and a Flutter tap is
  not input. A Flutter tap does open it in the first five seconds of a test,
  because Patrol starts each test from a `page.evaluate` that counts as a user
  gesture — which is why it looks as if it worked.
- **The players are new every run**: two ordinary accounts, onboarded, with a
  zero balance. The staked games in the fair-play files are played and funded
  by their seed, and the wallet files' money by theirs.
