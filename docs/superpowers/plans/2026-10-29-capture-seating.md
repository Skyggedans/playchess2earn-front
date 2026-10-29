# Capture Seating Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A player is seated at a Full (recordable) table only after granting camera, microphone and — where the browser can share a whole screen — the screen in the click that seats them. The grant is held app-wide until the game's LiveKit room publishes it, and the declared `screenCapable` travels with the create, accept and search calls.

**Architecture:** A keep-alive `CaptureGrantNotifier` in `recording/application` owns the tracks a click obtained, through `RequestCaptureGrantUseCase` → `CaptureDevicesRepository`. The repository has a web half for `getDisplayMedia`, `displaySurface` and the `ended` event, and a native stub. Every seating surface (Start the battle, Send challenge, Find an opponent, Join, Accept from the bell and the profile, the waiting room's Share again) goes through the notifier's `seat()`/`request()`. `RecordingRoom` publishes the held tracks with `handOver()`. A screen share that ends while the creator waits withdraws the lobby game through the existing cancel, and the shell says why. This is plan 3 of 4 for EG-639. It builds on plan 2's back (`screenCapable`, `FULL_TABLE_HELD`, GR-PRES-18), `playchess2earn-back/docs/superpowers/plans/2026-10-29-capture-enforcement.md`. Plan 1 is `playchess2earn-back/docs/superpowers/plans/2026-10-29-recording-privacy.md`.

**Tech Stack:** Flutter 3.44.2 / Dart 3.12, Riverpod 3 (riverpod_generator), Freezed 3.2, auto_mappr 2.15, retrofit, slang, livekit_client 2.8.0 (flutter_webrtc 1.4.0 → dart_webrtc 1.8.1 on the web), package:web 1.1.1.

**Spec:** `docs/superpowers/specs/2026-10-29-fair-play-capture-design.md`. The sections that apply are *Create form*, *Lobby*, *Holding the grant until the game starts*, *What counts as a screen*, *One Full table at a time*, *Consent* and *Decisions* 1–4. The EG-639 back↔front contract is items 1–4 and 7.

**Not in this plan (plan 4, in-game):** the lapse banner and its Restore click, `wcd`/`bcd` on the presence frame, `GameConclusionReason.captureLost` and its result copy, GR-PRES-17's front test (its row lands here in Task 8, Step 7, with `—` in the test columns, and plan 4 fills them), `RecModeChip`'s three channels (its doc comment "Screen capture is not among them" goes stale after Task 3), a mid-game switch to a tab or a window counting as a lapse, the media viewer, the spectator switch, and the `showToSpectators` swap of the two "Record … by default" toggles in Settings and onboarding (contract 8). Plan 4 also re-asks for the screen in a click for a rematch round or a return to the game page (see *Verified in livekit_client 2.8.0*).

## Global Constraints

- Claim EG-639 (assignee + In Progress) before the first edit. Work in a git worktree (superpowers:using-git-worktrees), because the checkout is shared.
- Read `.claude/skills/dart-style/SKILL.md` before the first `.dart` edit.
- Full ≡ `recordable == true`. Send `screenCapable` only for a recordable game. Off and undeclared send nothing: in a body that is `@JsonKey(includeIfNull: false)`, and on `PUT /lobby/{id}/accept` that is a null `@Query`, which retrofit drops.
- The `screenCapable` declaration is true exactly when this browser can capture a whole screen: not `lkPlatformIsWebMobile()`, `navigator.mediaDevices` has `getDisplayMedia`, and `getSupportedConstraints()` reports `displaySurface`. Native builds report false (spec decision 4).
- **The screen is asked first, before any `await` in the click handler.** `getDisplayMedia` needs the user's activation, and a camera prompt answered slowly would use it up. The guest check (sign-in redirect) comes before the request, so a guest is never prompted.
- The screen request prefers the whole screen (`video.displaySurface: 'monitor'`, `selfBrowserSurface: 'exclude'`). After the grant, the track's `displaySurface` must read `monitor`. Anything else is refused with "Share your entire screen, not a tab or a window" (spec wording).
- A refused source means no server call is made, the form stays filled, the lobby row stays, and a message names the missing source(s) and how to allow them in the browser's site settings.
- One grant belongs to one seat. While a grant is held for a waiting game, a search or a seated game, a new Full request is refused on the client with the FULL_TABLE_HELD sentence. The server's `409` + `ApiExceptionDto.error == "FULL_TABLE_HELD"` gets the same sentence.
- The client only knows the grants it holds. After `handOver` (the game's room took the tracks) or after a reload, nothing is held, so a second Full seat taken then is asked for in the browser and refused by the server's 409. That is accepted: the server is the rule, the client check only saves a prompt.
- A held grant must not outlive the seat it was asked for. A sign-out releases it (Task 2). A waiting seat whose game stopped waiting without our own cancel (a declined challenge, a server expiry, a cancel from another device) is released by the re-check in Task 2, so the camera, microphone and screen are not held for a table that no longer exists, and the next Full request is not refused for it.
- Every seating control is busy from its press until the grant and the server call have both settled: Start, Send challenge, Join, the bell's Accept and the profile's Accept. `request()` also shares a request still in the browser's prompts (Task 2), so a second press never opens a second picker.
- The fair-play note reads "Encrypted, kept 30 days, reviewed by a moderator only if reported." **Keep "Encrypted".** Plan 1's Task 6 settles it: on 2026-10-29 the owner said production is self-hosted MinIO on Google Cloud, where Compute Engine encrypts the volume at rest by default. Re-check plan 1's Task 6 before Task 5. If it ever says the word must go, drop it there.
- A seating handler reads autoDispose controllers inside the `call` closure it hands to `seat()`, never before the grant. The grant can take as long as the player spends in the browser's prompts. A handler checks `context.mounted` before touching UI after an await.
- i18n goes through the slang CLI: edit the `*_en.i18n.json` file beside the feature, then run `dart run slang`. After any `@riverpod`, `@freezed`, `@RestApi` or `@AutoMappr` edit, run `dart run build_runner build --delete-conflicting-outputs`. Generated files are gitignored and never staged.
- Before every commit: `dart format --output=none --set-exit-if-changed lib test tool packages/pc2e_responsive packages/pc2e_ui_kit && flutter analyze && bash tool/check_feature_boundaries.sh`. A RED test commit may fail `flutter analyze` (its types do not exist yet), but it must pass format and boundaries.
- Every task ends with a RED `test(scope): … must … (EG-639)` commit followed by the `feat`/`fix` commit that greens it. Subjects are one English sentence in present tense with a lowercase start, saying what is now true. Never add `Co-Authored-By`. Stage by explicit path, never `git add -A`. Never use `--no-verify`.
- Test traps from CLAUDE.md apply. A fake behind a provider read fails persistently. Pump `16 ms` after an invalidate. Font I/O happens only in `setUpAll`. Each `pumpWidget` into a reused scope gets a `UniqueKey()`.
- Ship after plan 2's back is deployed (the spec's deploy order). An older back ignores the new field and parameter.
- **Only the screen is held while a seat waits (owner's decision, 2026-10-29, after Task 2 was written).** The click still asks for camera, microphone and screen — that is the check, and it takes the permissions — but once the seat is a `waiting` game or a `searching` search, the camera and microphone are stopped at once and only the screen track stays held: no camera light for the hour a creator may wait. The camera and microphone turn on when the game starts, opened by the room (`setCameraEnabled`/`setMicrophoneEnabled`; the browser remembers the permission, so there is no second prompt). A `seated` grant (Join, an accepted challenge — the game starts at once) keeps all three for the room. Task 3 implements this; Tasks 2's tests stay as written.

### Verified in livekit_client 2.8.0 (pub cache), not assumed

- `LocalVideoTrack.createScreenShareTrack([ScreenShareCaptureOptions?])` calls `navigator.mediaDevices.getDisplayMedia` and returns a track whose `source` is `TrackSource.screenShareVideo`. It throws `TrackCreateException` on a mobile browser. The call reaches `getDisplayMedia` synchronously, with no await before it.
- `ScreenShareCaptureOptions` has `selfBrowserSurface`, `preferCurrentTab` and `captureScreenAudio`, but **no `displaySurface`**. The video constraints come from `toMediaConstraintsMap()`, so a subclass that adds `'displaySurface': 'monitor'` to that map is the way to ask for it.
- dart_webrtc's `MediaStreamTrackWeb.getSettings()` copies width, height and frameRate but **drops `displaySurface`**. Read `(track.mediaStreamTrack as MediaStreamTrackWeb).jsTrack.getSettings().displaySurface`, which is package:web `MediaTrackSettings`, behind `has('displaySurface')`. `MediaStreamTrackWeb` reaches the web build through `package:flutter_webrtc/flutter_webrtc.dart`.
- A refused or cancelled picker throws the String `'Unable to getDisplayMedia: …'`. Treat any throw as refused.
- `TrackEndedEvent` is `@internal` and not exported. `mediaStreamTrack.onEnded` is a single slot that `LocalTrack` already fills. Listen with `jsTrack.addEventListener('ended', …)` instead. Calling `stop()` ourselves does not fire `ended`.
- `LocalParticipant.publishVideoTrack(track)` and `publishAudioTrack(track)` publish a track that was made earlier. **Unpublishing disposes the track.** That covers room disconnect, a round's room being deleted, and leaving the page. `removePublishedTrack` → `pub.dispose()` → `LocalTrackPublication` onDispose → `track.dispose()` → `Track` onDispose → `stop()`. This happens whatever `RoomOptions.stopLocalTrackOnUnpublish` says. So the grant is held only until its first publish, and after that LiveKit owns the tracks. A rematch plays in the same room unless the room was deleted first (back `LiveKitService.deleteRoomAfterRound`, EG-546). A rematch accepted after the deletion, or a return to the game page, has no screen until a click asks for it again. That click is plan 4's.

## Review Focus

1. A second press while the browser's picker or permission prompt is still open (an impatient double-click on Start, Join or Accept) → one prompt and one server call. The button stays busy until both settle. Pinned in Task 2 (the notifier shares a request in flight), Task 6 (Start), Task 8 (Join) and Task 9 (Accept).
2. A player who already holds a Full table (waiting game, pending challenge, search) presses Join on another Rec row → told the FULL_TABLE_HELD sentence with no prompt and no accept call, and the table they hold keeps its tracks. Pinned in Task 8.
3. The screen share stops between the click and the server's answer (Stop sharing while Create is in flight) → the game just created is withdrawn at once and the player is told. No lobby game is left waiting without a screen. Pinned in Task 2.
4. A guest pressing Start the battle, Find an opponent or Join on a Rec row → sent to sign-in with no camera, microphone or screen prompt. Pinned in Tasks 6 and 8.
5. The page that asked is gone before the server answers, because the player navigated away mid-request and the closure's `ref` is dead → a failed seat releases a pending grant instead of leaving the browser's sharing bar up. A seat that succeeded keeps its grant. Pinned in Task 2.

---

### Task 1: The client can ask for a Full grant, screen first and whole screen only

**Files:**
- Create: `lib/src/features/recording/domain/entities/capture_grant.dart`
- Create: `lib/src/features/recording/domain/repositories/capture_devices_repository.dart`
- Create: `lib/src/features/recording/domain/usecases/request_capture_grant_use_case.dart`
- Create: `lib/src/features/recording/data/datasources/screen_capture.dart` (native stub, `library;` doc like `core/diagnostics/page_beacon.dart`)
- Create: `lib/src/features/recording/data/datasources/screen_capture_web.dart`
- Create: `lib/src/features/recording/data/repositories/capture_devices_repository_impl.dart`
- Modify: `lib/src/features/recording/application/providers.dart`
- Create: `test/support/fake_capture.dart`
- Test: `test/features/recording/request_capture_grant_test.dart`

**Interfaces:**
- Produces:
  ```dart
  // domain/entities/capture_grant.dart
  enum CaptureSource { camera, screen, microphone }      // the order sentences name them in
  enum CaptureWithdrawal { lobbyGame, search }

  @Freezed(fromJson: false, toJson: false)
  sealed class CaptureSeat with _$CaptureSeat {
    const factory CaptureSeat.pending() = PendingCaptureSeat;          // asked, server not answered yet
    const factory CaptureSeat.waiting(String gameId) = WaitingCaptureSeat;  // own lobby game or challenge
    const factory CaptureSeat.searching() = SearchingCaptureSeat;
    const factory CaptureSeat.seated(String gameId) = SeatedCaptureSeat;
  }

  @Freezed(fromJson: false, toJson: false)
  abstract class CaptureGrant with _$CaptureGrant {
    const factory CaptureGrant({
      required LocalVideoTrack camera,
      required LocalAudioTrack microphone,
      LocalVideoTrack? screen,                  // null where no screen can be shared
      @Default(CaptureSeat.pending()) CaptureSeat seat,
      @Default(false) bool isScreenLost,
    }) = _CaptureGrant;
    const CaptureGrant._();
    bool get isScreenCapable => screen != null;
  }

  @Freezed(fromJson: false, toJson: false)
  abstract class CaptureRefusal with _$CaptureRefusal {
    const factory CaptureRefusal({
      @Default(<CaptureSource>{}) Set<CaptureSource> missing,
      @Default(false) bool isWrongSurface,       // a tab or a window was picked
      @Default(false) bool isTableHeld,          // a grant already belongs to another seat
    }) = _CaptureRefusal;
  }

  @Freezed(fromJson: false, toJson: false)
  sealed class CaptureGrantOutcome with _$CaptureGrantOutcome {
    const factory CaptureGrantOutcome.granted(CaptureGrant grant) = CaptureGranted;
    const factory CaptureGrantOutcome.refused(CaptureRefusal refusal) = CaptureRefused;
  }

  // domain/repositories/capture_devices_repository.dart
  typedef ScreenCapture = ({bool isGranted, bool isWholeScreen, LocalVideoTrack? track});
  typedef CameraCapture = ({bool isGranted, LocalVideoTrack? track});
  typedef MicrophoneCapture = ({bool isGranted, LocalAudioTrack? track});
  abstract interface class CaptureDevicesRepository {
    bool get isScreenCaptureSupported;
    Future<ScreenCapture> captureScreen();
    Future<CameraCapture> openCamera();
    Future<MicrophoneCapture> openMicrophone();
    /// Calls [onEnded] when the browser ends [track]; returns the call that stops listening.
    void Function() whenEnded(LocalTrack track, void Function() onEnded);
  }

  // domain/usecases/request_capture_grant_use_case.dart
  class RequestCaptureGrantUseCase {
    const RequestCaptureGrantUseCase({required this._repository});
    Future<CaptureGrantOutcome> call({required bool isScreenCapable});
  }

  // data/datasources/screen_capture{,_web}.dart — top-level
  bool browserCanShareScreen();
  bool isWholeScreen(LocalVideoTrack track);
  void Function() whenTrackEnded(LocalTrack track, void Function() onEnded);

  // application/providers.dart
  @Riverpod(keepAlive: true) CaptureDevicesRepository captureDevicesRepository(Ref ref);
  @riverpod RequestCaptureGrantUseCase requestCaptureGrantUseCase(Ref ref);   // ref.watch(captureDevicesRepositoryProvider)
  @Riverpod(keepAlive: true) bool isScreenCaptureSupported(Ref ref);          // from the repository

  // test/support/fake_capture.dart
  enum FakeScreenAnswer { wholeScreen, tabOrWindow, refused }
  class FakeCaptureDevices implements CaptureDevicesRepository {
    FakeCaptureDevices({bool isScreenCaptureSupported = true, FakeScreenAnswer screen = .wholeScreen,
        bool isCameraGranted = true, bool isMicrophoneGranted = true, Completer<void>? screenGate});
    final List<CaptureSource> asked;           // in the order asked
    bool isStopped(LocalTrack track);
    void endScreen();                          // fires the last screen track's whenEnded callback
  }
  LocalVideoTrack fakeVideoTrack(TrackSource source);
  LocalAudioTrack fakeAudioTrack();
  DioException fullTableHeldError();           // 409, body {error: FULL_TABLE_HELD, message: …}
  ```

The fake tracks are real `LocalVideoTrack`/`LocalAudioTrack` objects. They are built through the `@internal` constructors over a fake webrtc_interface `MediaStream` and `MediaStreamTrack`, and the file carries `// ignore_for_file: invalid_use_of_internal_member`. Import those interfaces through `package:flutter_webrtc/flutter_webrtc.dart`, which re-exports `webrtc_interface`: `webrtc_interface` itself is only a transitive dependency, and importing it directly trips `depend_on_referenced_packages`. `isStopped` reads the fake track's stop count. `screenGate`, when given, holds the screen answer until the test completes it.

The repository impl picks the half with a conditional import, the way `core/diagnostics/page_beacon.dart` is picked: `import '…/data/datasources/screen_capture.dart' if (dart.library.js_interop) '…/data/datasources/screen_capture_web.dart';`. Only the web half may name `MediaStreamTrackWeb`, which exists only under `dart.library.js_interop`.

The web half does three things. `browserCanShareScreen` follows the rule in Global Constraints, with every JS property read behind `has(…)` (an absent property is undefined, not false). `isWholeScreen` reads `jsTrack.getSettings()` and compares `displaySurface` to `'monitor'`. `whenTrackEnded` adds and removes an `'ended'` listener on `jsTrack`. The native stub returns `false`, `false` and a no-op.

The repository impl asks for the screen through a private `ScreenShareCaptureOptions` subclass, `const` and built with `selfBrowserSurface: 'exclude'`. Its `toMediaConstraintsMap()` returns `{...super.toMediaConstraintsMap(), 'displaySurface': 'monitor'}`. Camera and microphone open through `LocalVideoTrack.createCameraTrack()` and `LocalAudioTrack.create()`. A throw becomes `isGranted: false`.

The use case asks for the screen first, and only when `isScreenCapable`. A track that is not the whole screen is stopped and counts as `isWrongSurface` with `screen` missing. Then it asks for the camera and the microphone, each on its own. On any refusal it stops every track it got and returns `refused` with each missing source.

- [ ] **Step 1: Write the failing tests** (`request_capture_grant_test.dart`, `RequestCaptureGrantUseCase(repository: FakeCaptureDevices(...))`)

```dart
test('a whole screen, a camera and a microphone make a grant')          // granted; grant.screen != null; grant.seat == const CaptureSeat.pending()
test('the screen is asked before the camera and the microphone')        // devices.asked == [screen, camera, microphone]
test('a device that cannot share a screen is granted on camera and microphone')  // isScreenCapable: false → asked == [camera, microphone]; grant.screen == null
test('a tab or a window is refused as not the whole screen')            // tabOrWindow → refused(isWrongSurface: true, missing: {screen}); that track stopped
test('a refused camera hands back what was already opened')             // isCameraGranted: false → missing == {camera}; screen and microphone tracks stopped
test('every missing source is named')                                   // screen refused + microphone refused → missing == {screen, microphone}
```

- [ ] **Step 2: Run them. Expect FAIL** (the types do not exist)

Run: `flutter test test/features/recording/request_capture_grant_test.dart`

- [ ] **Step 3: Commit the RED test**

```bash
git add test/support/fake_capture.dart test/features/recording/request_capture_grant_test.dart
git commit -m "test(recording): a Full grant must ask for the screen first and accept only the whole screen, then the camera and the microphone, refuse a tab or a window by name, and stop every track it opened when any source is refused (EG-639)"
```

- [ ] **Step 4: Implement** the files above, then `dart run build_runner build --delete-conflicting-outputs`.

- [ ] **Step 5: Run the tests. Expect PASS.** Then run the pre-commit gate.

- [ ] **Step 6: Commit**

```bash
git add lib/src/features/recording/domain/entities/capture_grant.dart lib/src/features/recording/domain/repositories/capture_devices_repository.dart lib/src/features/recording/domain/usecases/request_capture_grant_use_case.dart lib/src/features/recording/data/datasources/screen_capture.dart lib/src/features/recording/data/datasources/screen_capture_web.dart lib/src/features/recording/data/repositories/capture_devices_repository_impl.dart lib/src/features/recording/application/providers.dart
git commit -m "feat(recording): the client can ask for a Full game's capture — a browser that can share a whole screen and report it is asked for the screen first, in the click, preferring the entire screen and refusing a tab or a window, then the camera and the microphone, and a refusal stops every track already opened (EG-639)"
```

### Task 2: The grant is held app-wide until its game's room takes it, and a lost screen withdraws the waiting seat

**Files:**
- Create: `lib/src/features/recording/application/capture_grant.dart`
- Create: `lib/src/features/recording/integration/providers.dart`
- Create: `lib/src/features/matchmaking/integration/matchmaking_adapter.dart`
- Create: `lib/src/features/lobby/domain/usecases/get_lobby_game_use_case.dart` (wraps `LobbyRepository.getGameById`, which exists and has no use case yet)
- Modify: `lib/src/features/lobby/application/providers.dart` (`getLobbyGameUseCase`, which **`ref.watch`es** `lobbyRepositoryProvider`: `getGameById` runs on the data source's cancel token, so a `ref.read` repository would be cancelled mid-request), `lib/src/features/lobby/integration/lobby_adapter.dart` (`lobbyGameStatus`)
- Test: `test/features/recording/capture_grant_test.dart`

**Interfaces:**
- Consumes: Task 1's entities, `requestCaptureGrantUseCaseProvider`, `isScreenCaptureSupportedProvider` and `captureDevicesRepositoryProvider` (for `whenEnded`). `cancelLobbyGame(Ref, String)` and the new `lobbyGameStatus(Ref, String)` come from `lobby/integration/lobby_adapter.dart`. `currentUserProvider` (keepAlive) for the sign-out release.
- Produces:
  ```dart
  sealed class CaptureSeating<T> { const CaptureSeating(); }
  final class CaptureSeated<T> extends CaptureSeating<T> { const CaptureSeated(this.result); final T result; }
  final class CaptureSeatRefused<T> extends CaptureSeating<T> { const CaptureSeatRefused(this.refusal); final CaptureRefusal refusal; }

  @Riverpod(keepAlive: true)
  class CaptureGrantNotifier extends _$CaptureGrantNotifier {           // → captureGrantProvider
    @override CaptureGrant? build();                                   // null = nothing held; onDispose releases; ref.listen(currentUserProvider): a change of user id releases
    /// Must be the first await of the click. Returns the request still in the
    /// browser's prompts when there is one (no second picker); reuses a pending
    /// grant unless its screen is lost (then releases it and asks anew); refuses
    /// (isTableHeld) while one is held for any other seat, and on a waiting seat
    /// starts recheckWaiting() in the background; asks otherwise.
    Future<CaptureGrantOutcome> request();
    /// Off: call(null), nothing asked or held. Full: request → refused ⇒ call never made;
    /// call(grant.isScreenCapable) fails ⇒ abandon() and rethrow; succeeds ⇒ holdFor(seatOf(result)).
    Future<CaptureSeating<T>> seat<T>({
      required bool isRecordable,
      required Future<T> Function(bool? screenCapable) call,
      required CaptureSeat Function(T result) seatOf,
    });
    void holdFor(CaptureSeat seat);          // a grant whose screen is already lost withdraws at once
    Future<void> abandon();                  // releases only a grant still pending
    CaptureGrant? handOver(String gameId);   // seat waiting(gameId) or seated(gameId): stop listening, forget, return (lost screen stopped and dropped); else null
    Future<void> releaseFor(String gameId);  // when held for waiting/seated(gameId)
    Future<void> releaseSearch();            // when held for searching()
    Future<void> release();                  // stop every held track, forget; safe twice
    /// Held for waiting(id): asks lobbyGameStatus(id); canceled or gone (null) ⇒ release(), nothing announced;
    /// waiting, accepted or an error ⇒ keep. Run by a 60 s Timer.periodic while a waiting seat is held
    /// (cancelled when the seat changes or the grant goes) and after every isTableHeld refusal.
    Future<void> recheckWaiting();
  }

  @Riverpod(keepAlive: true)
  class CaptureWithdrawnNotifier extends _$CaptureWithdrawnNotifier {  // → captureWithdrawnProvider
    @override CaptureWithdrawal? build() => null;
    void announce(CaptureWithdrawal withdrawal);
    void clear();
  }

  // matchmaking/integration/matchmaking_adapter.dart
  Future<void> leaveMatchmaking(Ref ref);    // ref.read(cancelMatchmakingUseCaseProvider)()

  // lobby/integration/lobby_adapter.dart
  /// The lobby game's status, or null when the server answers 404. Holds a
  /// ref.listen subscription on getLobbyGameUseCaseProvider for the length of
  /// the call (closed in finally): a bare ref.read from the keepAlive notifier
  /// would let the autoDispose chain dispose and cancel the GET.
  Future<LobbyStatus?> lobbyGameStatus(Ref ref, String id);
  ```
  `recording/integration/providers.dart` exports `captureGrantProvider`, `CaptureGrantNotifier`, `CaptureSeating`, `CaptureSeated`, `CaptureSeatRefused`, `captureWithdrawnProvider` and `isScreenCaptureSupportedProvider`. It also re-exports the Task 1 entity types other features name: `CaptureGrant`, `CaptureSeat` and its four variants, `CaptureRefusal`, `CaptureSource` and `CaptureWithdrawal`.

When a grant is taken, the notifier listens for its screen's end through `whenEnded`. On the end it acts by seat:

- `waiting(id)`: call `cancelLobbyGame(ref, id)`. If that succeeds, `announce(.lobbyGame)`. Then `release()`. A cancel the server refuses (the game already started) announces nothing.
- `searching()`: call `leaveMatchmaking(ref)`, then `announce(.search)` and `release()`.
- `pending` or `seated`: set `isScreenLost`. For a seated game the server's lapse rule takes over.

- [ ] **Step 1: Write the failing tests** (`ProviderContainer` overriding `captureDevicesRepositoryProvider` with `FakeCaptureDevices`, `currentUserProvider` with a signed-in user (it has no default and throws otherwise), plus `lobbyRepositoryProvider` and `matchmakingRepositoryProvider` with recording fakes that use `noSuchMethod` for the rest; let async work settle with `pumpEventQueue()`)

```dart
test('a grant asked in the click is held, not released')                       // state != null; seat pending; no track stopped
test('a second request while one is pending asks nothing more')                // devices.asked.length == 3 after two requests
test('a second request while the first is still in the prompts opens no second picker')  // screenGate; request() twice before completing it → identical(first, second) future; asked.length == 3  (Review Focus 1)
test('a pending grant whose screen was lost is not handed out again')          // pending; endScreen(); request() → old tracks stopped; asked.length == 6
test('a request while a grant belongs to another table is refused as held')    // holdFor(waiting('g1')); request() → refused(isTableHeld: true); asked unchanged
test('an unrecorded seat asks for nothing and holds nothing')                  // seat(isRecordable: false) → call(null); state null; asked empty
test('a refused grant never makes the call')                                   // camera refused → CaptureSeatRefused; call never invoked
test('the seat the server took holds the grant')                               // call returns 'g2'; seatOf → waiting('g2'); state.seat == waiting('g2')
test('a seat the server refused lets a pending grant go')                      // call throws → rethrown; tracks stopped; state null
test('a call that throws after its page is gone still lets the grant go')      // call throws StateError('ref disposed') → tracks stopped; state null  (Review Focus 5)
test("the held game's room takes the tracks, once, without stopping them")     // holdFor(seated('g1')); handOver('g1') == grant; state null; second handOver null; no track stopped
test("another game's room takes nothing")                                       // handOver('g9') == null; state unchanged
test('a creator who stops sharing while waiting has the game withdrawn and is told')  // holdFor(waiting('g1')); endScreen() → cancelGame('g1'); captureWithdrawnProvider == lobbyGame; camera and mic stopped; state null
test('a screen that stops before the server answers withdraws the seat it is then held for')  // pending; endScreen(); holdFor(waiting('g1')) → cancelGame('g1')  (Review Focus 3)
test('a withdrawal the server refuses announces nothing')                      // cancelGame always throws → captureWithdrawnProvider null; state null
test('a search that loses its screen is left and the player told')             // holdFor(searching()); endScreen() → cancelSearch called; withdrawn == search
test('releasing for a game the grant is not held for keeps it')                // holdFor(waiting('g1')); releaseFor('g9') → state unchanged
test('a waiting seat whose game was cancelled elsewhere is let go')            // holdFor(waiting('g1')); getGameById('g1') → status canceled; recheckWaiting() → tracks stopped; state null; withdrawn null
test('a waiting seat whose game started is kept for its room')                 // getGameById → accepted; recheckWaiting() → state unchanged
test('a held-table refusal re-checks the table it is held for')                // holdFor(waiting('g1')); game gone (404); request() → refused(isTableHeld); after pumpEventQueue state null, so the next request() asks
test('signing out lets the grant go')                                          // holdFor(waiting('g1')); currentUser → null → tracks stopped; state null
```

- [ ] **Step 2: Run them. Expect FAIL.** Run: `flutter test test/features/recording/capture_grant_test.dart`

- [ ] **Step 3: Commit the RED test**: `test(recording): a capture grant must be held app-wide from the click until its game's room takes it, be let go when the seat it was asked for is refused, refuse a second table while it belongs to one, and withdraw a waiting game or a search whose screen share stops (EG-639)`

- [ ] **Step 4: Implement** the files above, then `dart run build_runner build --delete-conflicting-outputs`.

- [ ] **Step 5: Run the tests. Expect PASS.** Then run the gate.

- [ ] **Step 6: Commit**: `feat(recording): a Full grant is held for the whole app from the click that asked for it until its game's room takes the tracks — a refused seat lets a pending grant go, a second Full table is refused while one holds it, a table that stopped waiting elsewhere or a sign-out lets it go, and a screen share that stops while its owner waits withdraws the lobby game through the existing cancel or leaves the search (EG-639)`

### Task 3: The game's room publishes the held tracks, screen included — and a waiting seat holds only the screen

**Files:**
- Modify: `lib/src/features/recording/application/recording_room.dart:191-219` (`_publishMedia`)
- Modify: `lib/src/features/recording/application/capture_grant.dart` (`holdFor`), and Task 1's `CaptureGrant` entity if the camera and microphone have to become optional on it
- Test: `test/features/recording/recording_room_publish_test.dart`, `test/features/recording/capture_grant_test.dart` (three tests added)

**Owner's decision (see Global Constraints):** `holdFor(.waiting(id))` and `holdFor(.searching())` stop the grant's camera and microphone and keep only its screen; `holdFor(.seated(id))` keeps all three. How the grant then carries "screen only" (nullable camera/microphone on `CaptureGrant`, or a separate screen-only shape) is the implementer's choice, as long as `handOver` returns what is still live and the tests below hold. `publishPlayerMedia` publishes whatever live tracks `held` carries and opens with `setCameraEnabled(true)`/`setMicrophoneEnabled(true)` any of camera or microphone it does not carry.

**Interfaces:**
- Consumes: `captureGrantProvider.notifier.handOver(gameId)` (Task 2).
- Produces:
  ```dart
  /// Publishes a player's media: the tracks granted in the click when [held]
  /// carries them, the devices opened now otherwise (a reload, a later round).
  @visibleForTesting
  Future<RecordingRoomError?> publishPlayerMedia(LocalParticipant participant, CaptureGrant? held);
  ```

`_publishMedia(room)` becomes `publishPlayerMedia(localParticipant, ref.read(captureGrantProvider.notifier).handOver(gameId))`. When `held` is given, the function calls `publishVideoTrack(camera)`, `publishAudioTrack(microphone)`, and `publishVideoTrack(screen)` when there is a screen. Each is wrapped in its own try. A failure there is `.streamUnavailable`, and the rest are still published. With `held == null` the current `setCameraEnabled`/`setMicrophoneEnabled` path and its error mapping stay as they are. The class doc gains a sentence: published tracks belong to LiveKit and are stopped when they are unpublished.

- [ ] **Step 1: Write the failing tests.** `_FakeParticipant implements LocalParticipant` records `publishVideoTrack`, `publishAudioTrack`, `setCameraEnabled` and `setMicrophoneEnabled` calls. Its publish methods return a `noSuchMethod` publication fake. Tracks come from `fakeVideoTrack`/`fakeAudioTrack`.

```dart
test('the tracks granted in the click are published, the screen included')   // published == [camera, microphone, screen]; setCameraEnabled never called
test('a grant without a screen publishes camera and microphone')              // published == [camera, microphone]
test('without a held grant the devices are opened as before')                 // setCameraEnabled(true) and setMicrophoneEnabled(true) called once each
test('a held track that fails to publish reads as stream unavailable')        // publishVideoTrack(camera) throws → .streamUnavailable; microphone still published
test('a screen-only grant publishes the screen and opens the camera and microphone') // held carries only the screen → publishVideoTrack(screen); setCameraEnabled(true) and setMicrophoneEnabled(true) once each
// capture_grant_test.dart
test('a waiting seat keeps only the screen — camera and microphone stop at once')  // holdFor(waiting('g1')) → camera.stopped && microphone.stopped; screen not stopped; state.seat == waiting('g1')
test('a search keeps only the screen')                                             // holdFor(searching()) → camera and microphone stopped; screen live
test('a seated grant keeps all three for its room')                                // holdFor(seated('g1')) → nothing stopped; handOver('g1') carries camera, microphone and screen
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/recording/recording_room_publish_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(recording): a Full game's room must publish the camera, microphone and screen granted in the click, open the camera and microphone itself when only the screen was held, and a waiting game or a search must keep nothing but the screen (EG-639)`
- [ ] **Step 4: Implement**, then run build_runner.
- [ ] **Step 5: Run. Expect PASS.** Also run `flutter test test/features/recording`, because the reconnect and report tests must stay green. Then run the gate.
- [ ] **Step 6: Commit**: `feat(recording): the camera stays off while a Full game waits — a waiting game or a search keeps only the screen the click shared, the camera and microphone stop the moment the seat is held and turn on when the game's room opens them, and a game that starts at once publishes all three tracks the click granted (EG-639)`

### Task 4: The create, accept and search calls declare `screenCapable`

**Files:**
- Modify: `lib/src/features/lobby/data/models/lobby.dart:42-57` (`CreateGameRequest`: `copyWith: true`, `@JsonKey(includeIfNull: false) bool? screenCapable`)
- Modify: `lib/src/features/lobby/data/api/lobby_api.dart:59-63` (`acceptGame` gains `@Query('screenCapable') bool? screenCapable`)
- Modify: `lib/src/features/lobby/data/datasources/lobby_remote_datasource.dart`, `lib/src/features/lobby/domain/repositories/lobby_repository.dart`, `lib/src/features/lobby/data/repositories/lobby_repository_impl.dart`
- Modify: `lib/src/features/lobby/domain/usecases/accept_lobby_game_use_case.dart`, `create_lobby_game_use_case.dart`
- Modify: `lib/src/features/lobby/application/providers.dart:175` (`IncomingChallengesController.accept`), `:228` (`LobbyController.acceptGame`)
- Modify: `lib/src/features/lobby/integration/lobby_adapter.dart`
- Modify: `lib/src/features/create_game/domain/usecases/create_public_game_use_case.dart`, `create_challenge_game_use_case.dart`, `lib/src/features/create_game/application/providers.dart:14-50`
- Modify: `lib/src/features/matchmaking/data/models/matchmaking.dart:37-48` (`MatchmakingSearchRequest`: `copyWith: true`, the same field)
- Modify: `lib/src/features/matchmaking/domain/repositories/matchmaking_repository.dart`, `data/repositories/matchmaking_repository_impl.dart:21-27`, `domain/usecases/start_matchmaking_use_case.dart`, `application/providers.dart:103-111`
- Modify (fakes that override the changed signatures): `test/features/lobby/guest_join_test.dart`, `test/features/lobby/lobby_side_reads_refresh_test.dart`, `test/features/matchmaking/matchmaking_controller_test.dart`, `test/features/matchmaking/matchmaking_page_lifecycle_test.dart`, `test/features/create_game/create_stays_in_lobby_test.dart`
- Test: `test/features/lobby/lobby_wire_test.dart`, `test/features/matchmaking/matchmaking_wire_test.dart`

**Interfaces:**
- Produces (each `screenCapable` is the optional named `bool? screenCapable`, passed through unchanged):
  ```dart
  LobbyRepository.acceptGame(String id, {bool? screenCapable}); LobbyRepository.createGame(Game game, {bool? screenCapable});
  AcceptLobbyGameUseCase.call({required String id, bool? screenCapable}); CreateLobbyGameUseCase.call({required Game game, bool? screenCapable});
  LobbyController.acceptGame(String id, {bool? screenCapable}) → Future<Game>;
  IncomingChallengesController.accept(Game challenge, {bool? screenCapable}) → Future<Game>;
  Future<Game> createLobbyGame(Ref ref, Game game, {bool? screenCapable});
  Future<Game> acceptLobbyGame(Ref ref, String id, {bool? screenCapable});   // new; bumps lobbyListRevisionProvider like the others
  CreatePublicGameUseCase({required Future<Game> Function(Game, {bool? screenCapable}) createGame}); call(Game draft, {bool? screenCapable});
  CreateChallengeGameUseCase(same port); call(Game draft, {required String nickname, bool? screenCapable});
  CreateGameController.create(Game game, {bool? screenCapable}); createChallenge(Game game, {required String nickname, bool? screenCapable});
  MatchmakingRepository.startSearch(Game draft, {bool? screenCapable}); StartMatchmakingUseCase.call(Game draft, {bool? screenCapable});
  MatchmakingController.start(Game draft, {bool? screenCapable});
  ```

auto_mappr skips an optional target parameter that has no source (verified in auto_mappr 2.15 `class_body_builder.dart`). The repositories therefore set the field with `gameToCreateGameRequest(game).copyWith(screenCapable: screenCapable)` and `gameToMatchmakingSearchRequest(draft).copyWith(…)`.

- [ ] **Step 1: Write the failing tests.** They go through `LobbyRepositoryImpl` → `LobbyRemoteDataSource` → `LobbyApi`, and `MatchmakingRepositoryImpl` likewise, over a `Dio` whose `HttpClientAdapter` records the `RequestOptions` and answers 500, so nothing is decoded. Each test expects the call to throw and then reads what was sent. The pattern is from `test/core/network/content_type_interceptor_test.dart`.

```dart
test('a recorded create declares the screen in its body')        // createGame(game, screenCapable: true) → (sent.data as Map)['screenCapable'] == true
test('an unrecorded create leaves the declaration out')          // screenCapable: null → !(sent.data as Map).containsKey('screenCapable')
test('a recorded accept declares the screen as a query parameter')  // acceptGame('g1', screenCapable: false) → sent.queryParameters['screenCapable'] == false; path '/lobby/g1/accept'
test('an accept with nothing to declare sends no parameter')     // acceptGame('g1') → !sent.queryParameters.containsKey('screenCapable')
// matchmaking_wire_test.dart
test('a recorded search declares the screen in its body')
test('an unrecorded search leaves the declaration out')
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/lobby/lobby_wire_test.dart test/features/matchmaking/matchmaking_wire_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(lobby): a recorded create, accept and matchmaking search must declare screenCapable the way the server reads it — in the body, as the accept's query parameter — and an unrecorded one must send nothing (EG-639)`
- [ ] **Step 4: Implement** the signatures, then run build_runner. In the five listed test files, add `{bool? screenCapable}` to the fakes' overrides (`acceptGame`, `createGame`, `startSearch`) and to the `CreatePublicGameUseCase(createGame: …)` closure.
- [ ] **Step 5: Run.** `flutter test test/features/lobby test/features/matchmaking test/features/create_game`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(lobby): creating a game, accepting one, accepting a challenge and starting a matchmaking search can now declare screenCapable — in the create and search bodies and as the accept's query parameter — and send nothing when there is nothing to declare (EG-639)`

### Task 5: The create form offers Off and Full at every stake

**Files:**
- Modify: `lib/src/features/create_game/presentation/sections/fair_play_section.dart` (whole file: both options always, `required this._isScreenCapable`, `_Caps(isScreenCapable)`, `_FpOption._onTap` non-null)
- Modify: `lib/src/features/create_game/presentation/widgets/create_game_form.dart:113-117` (passes `isScreenCapable: ref.watch(isScreenCaptureSupportedProvider)`, read once like `isFreePlayOnly`)
- Create: `lib/src/features/create_game/domain/fair_play_default.dart`
- Modify: `lib/src/features/create_game/application/providers.dart:68-95` (`NewGameDraft.update`, `_seed`)
- Modify: `lib/src/features/home/i18n/home_en.i18n.json` (`cg.fairPlayNote`, new `cg.fairPlayInfoNoScreen`, remove `cg.fpRequired`)
- Test: `test/features/create_game/fair_play_section_test.dart` (rewrite), `test/features/create_game/fair_play_caps_test.dart` (update), `test/features/create_game/fair_play_default_test.dart`, `test/features/create_game/free_play_test.dart` (one test)

**Interfaces:**
- Consumes: `isScreenCaptureSupportedProvider` (recording `integration/providers.dart`).
- Produces:
  ```dart
  const FairPlaySection({super.key, required Game game, required void Function(Game) onGameUpdated, required bool isScreenCapable, VoidCallback? onHowItWorks});
  /// [next] with Full switched on when the stake went from zero to some, and off when it went back to zero.
  Game withFairPlayDefault(Game previous, Game next);
  ```

The rest of this task is settled as follows:

- The Full glyphs, in order, are `Icons.videocam_outlined`, `Icons.desktop_windows_outlined` and `Icons.mic_none_rounded`. The screen glyph is absent when `!isScreenCapable`.
- The info tooltip reads `fairPlayInfoNoScreen` on such a device: "Recording both players makes a result reviewable if it is ever disputed. This device can't share a screen, so Full records the camera and the microphone."
- The note reads "Encrypted, kept 30 days, reviewed by a moderator only if reported." (see Global Constraints).
- The section reads `_game.recordable` alone. Today it computes `_game.recordable || isStaked`, which would keep Full drawn as selected (and the note shown) after a staked player picked Off, while the draft sends `recordable: false`. The note stays under Full only.
- `_seed` sets `recordable: !bet.isZero`.
- `update` stores `withFairPlayDefault(state, game)`.
- The class doc drops the "a staked game must be recorded" and "no getDisplayMedia anywhere" paragraphs.

- [ ] **Step 1: Write the failing tests**

```dart
// fair_play_section_test.dart (rewritten; pump passes isScreenCapable: true)
testWidgets('a staked game offers Off and Full')                    // bet 10 → find.text('Off') and find.text('Full') each findsOneWidget; 'Required' findsNothing
testWidgets('choosing Off at a stake reports the change')           // tap Off → updated.recordable == false
testWidgets('Off at a stake is drawn as chosen and hides the note')  // bet 10, recordable false → the fairPlayNote text findsNothing
testWidgets('choosing Full on a free game reports the change')      // kept
testWidgets('the note says recordings are kept 30 days')            // find.textContaining('kept 30 days') findsOneWidget
// fair_play_caps_test.dart
testWidgets('Full shows camera, screen and microphone in that order')   // three icons; getCenter dx camera < screen < mic
testWidgets('a device that cannot share a screen shows two glyphs and says why')  // isScreenCapable: false → desktop icon findsNothing; find.byTooltip(cg.fairPlayInfoNoScreen) findsOneWidget
// fair_play_default_test.dart
test('a stake set on a free draft turns Full on')                  // (bet 0, Off) → (bet 10) ⇒ recordable true
test('a stake taken back to zero turns Full off')                  // (bet 10, Full) → (bet 0) ⇒ false
test('a choice made at a stake survives a new amount')             // (bet 10, Off) → (bet 20, Off) ⇒ false
// free_play_test.dart
test('a fresh draft is Full when staked and Off when free')        // isRealMoneyAllowed true → recordable true; false → recordable false
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/create_game/fair_play_section_test.dart test/features/create_game/fair_play_caps_test.dart test/features/create_game/fair_play_default_test.dart test/features/create_game/free_play_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(home): the fair-play choice must offer Off and Full at every stake, default to Full once staked and to Off while free, draw camera, screen and microphone where a screen can be shared and two glyphs with the reason where it cannot, and say recordings are kept 30 days (EG-639)`
- [ ] **Step 4: Implement**, then `dart run slang`.
- [ ] **Step 5: Run.** `flutter test test/features/create_game`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(home): the creator chooses Off or Full at any stake again — Full is the default once a stake is set and Off while the game is free, Full draws camera, screen and microphone (two glyphs and the reason on a device that cannot share a screen), and the note says recordings are kept 30 days (EG-639)`

### Task 6: Start the battle, Send challenge and Find an opponent ask in the click

Two review gates, each with its own RED and green commit: **Part A** is the copy and the adapter every seating surface uses, **Part B** wires the create form and the challenge dialog to it.

#### Part A: the refusal sentences and the capture adapter

**Files:**
- Create: `lib/src/features/recording/integration/capture_adapter.dart`
- Modify: `lib/src/features/recording/i18n/recording_en.i18n.json` (new `capture` namespace)
- Test: `test/features/recording/capture_refusal_text_test.dart`

**Interfaces:**
- Consumes: `captureGrantProvider` (Task 2), `apiErrorCodeOf` (`core/network/api/api_error_code.dart`).
- Produces:
  ```dart
  // recording/integration/capture_adapter.dart
  String captureRefusalText(BuildContext context, CaptureRefusal refusal);
  String? fullTableHeldText(BuildContext context, Object error);   // apiErrorCodeOf(error) == 'FULL_TABLE_HELD'
  Future<void> releaseCaptureFor(Ref ref, String gameId);          // captureGrantProvider.notifier.releaseFor
  ```
  The `capture` copy in the recording i18n file:
  ```json
  "requires": "This game requires {sources}.",
  "sourceCamera": "camera", "sourceScreen": "screen", "sourceMicrophone": "microphone", "and": "and",
  "howToAllow": "Allow them for this site in your browser's site settings, then try again.",
  "wholeScreenOnly": "Share your entire screen, not a tab or a window.",
  "fullTableHeld": "You already have a recorded game open. Finish or cancel it before taking another.",
  "withdrawnGame": "You stopped sharing your screen, so your game left the lobby and any stake is back in your balance.",
  "withdrawnSearch": "You stopped sharing your screen, so your search was stopped."
  ```

`captureRefusalText` picks its sentence in this order:

- `isTableHeld` gives `fullTableHeld`.
- Otherwise `isWrongSurface` with `missing == {screen}` gives `wholeScreenOnly`.
- Otherwise the result is `requires(sources: …)` followed by `howToAllow`, with `wholeScreenOnly` appended when `isWrongSurface`. The sources are named in `CaptureSource` order (camera, screen, microphone) and joined as "a", "a and b" or "a, b and c".

- [ ] **Step A1: Write the failing tests**

```dart
// capture_refusal_text_test.dart (Builder under TranslationProvider)
testWidgets('one missing source is named on its own')                  // {camera} → 'This game requires camera. Allow them …'
testWidgets('missing sources are named camera, screen and microphone') // all three → '… requires camera, screen and microphone. …'
testWidgets('a tab or a window gets its own sentence')                 // isWrongSurface, {screen} → wholeScreenOnly
testWidgets('a table already held says so')                            // isTableHeld → fullTableHeld
testWidgets('only FULL_TABLE_HELD from the server is recognised')      // fullTableHeldError() → sentence; a 400 with RG_STAKE_LIMIT → null
```

- [ ] **Step A2: Run. Expect FAIL.** Run: `flutter test test/features/recording/capture_refusal_text_test.dart`
- [ ] **Step A3: Commit the RED test**: `test(recording): a refused capture must name every missing source in the order camera, screen and microphone with how to allow them, say a tab or a window in its own words, and recognise FULL_TABLE_HELD and nothing else (EG-639)`
- [ ] **Step A4: Implement**, then run `dart run slang`.
- [ ] **Step A5: Run. Expect PASS.** Then run the gate.
- [ ] **Step A6: Commit**: `feat(recording): a refused capture is said in one sentence that names the missing sources and how to allow them in the browser, a tab or a window and a table already held each in their own words (EG-639)`

#### Part B: Start the battle, Send challenge and Find an opponent

**Files:**
- Modify: `lib/src/features/create_game/presentation/sections/start_game_section.dart:79-144` (`submit`, `findOpponent`; a capture refusal is shown through the file's existing `_RefusalNotice(message:)`, the one the stake cap and the breather already use, not a new widget)
- Modify: `lib/src/features/create_game/presentation/dialogs/challenge_dialog.dart` (adds `FairPlaySection(isScreenCapable: ref.watch(isScreenCaptureSupportedProvider))` after `TimeControlSection`; the stake section's callback stores `withFairPlayDefault(draft.value, game)`; `submit` goes through `seat()`)
- Modify: `test/features/create_game/create_stays_in_lobby_test.dart` (its Full staked draft now asks, so it overrides `captureDevicesRepositoryProvider` with `FakeCaptureDevices()`; this is the only existing test that presses Start while signed in)
- Test: `test/features/create_game/start_capture_test.dart`, `test/features/create_game/challenge_dialog_test.dart` (two tests), `test/features/create_game/guest_start_test.dart` (assert no prompt)

**Interfaces:**
- Consumes: `captureGrantProvider` and `seat()` (Task 2). `captureRefusalText`/`fullTableHeldText` (Part A). `CreateGameController.create/createChallenge(…, screenCapable:)` (Task 4). `withFairPlayDefault` and `FairPlaySection(isScreenCapable:)` (Task 5).

`submit` keeps its guards (busy, refused, guest → sign-in) and then calls `seat(isRecordable: _game.recordable, call: (cap) => ref.read(createGameControllerProvider.notifier).create(_game, screenCapable: cap), seatOf: (created) => .waiting(created.id))`.

- `CaptureSeatRefused` sets a `useState<CaptureRefusal?>` that is shown as the inline notice and cleared on the next press.
- An error shows `fullTableHeldText ?? responsibleRefusalText ?? createError` through `AppSnack.error`.
- `creating` stays true from the press until the grant and the call have both settled.

`findOpponent`:

- On a Full draft, after the guards, it calls `request()`. `refused` shows the inline notice and stays put. `granted` leaves the grant pending, updates the draft and goes to `PlayRoute`.
- An Off draft navigates as before.

The challenge dialog's refusal and error messages use its existing `ScaffoldMessenger` snack.

- [ ] **Step B1: Write the failing tests** (`ProviderScope` with `FakeCaptureDevices` and a recording `CreatePublicGameUseCase`/`CreateChallengeGameUseCase` override, using the `_pump` in `create_stays_in_lobby_test.dart` as the template)

```dart
// start_capture_test.dart
testWidgets('Start on a Full draft asks first and declares the screen')        // asked == [screen, camera, microphone]; created with screenCapable true; grant.seat == waiting('g7')
testWidgets('a refused source keeps the form, makes no game and says which and how')  // camera refused → createGame never called; requires(sources: 'camera') and howToAllow visible
testWidgets('a tab or a window is refused in its own words')                   // tabOrWindow → wholeScreenOnly visible
testWidgets('Start on an Off draft asks for nothing and declares nothing')     // asked empty; screenCapable null
testWidgets('FULL_TABLE_HELD from the server is said in its own words and the grant let go')  // createGame always throws fullTableHeldError() → snack fullTableHeld; tracks stopped
testWidgets('a second press while the picker is open asks once and creates once')  // screenGate; tap Start twice; complete → asked.length == 3; createGame calls == 1  (Review Focus 1)
testWidgets('Find an opponent on a Full draft asks in the click, then goes to the search')  // location '/play'; grant.seat == pending()
testWidgets('Find an opponent refused stays on the form and says why')         // microphone refused → location '/'; requires(sources: 'microphone') visible
// guest_start_test.dart (signed out; FakeCaptureDevices overridden)
testWidgets('a guest starting a Full game is sent to sign-in without a prompt')  // asked isEmpty  (Review Focus 4)
// challenge_dialog_test.dart
testWidgets('a challenge offers Off and Full, Full by default at a stake')
testWidgets('sending a Full challenge asks first and holds the grant for it')   // grant.seat == waiting(created.id)
```

- [ ] **Step B2: Run. Expect FAIL.** Run: `flutter test test/features/create_game`
- [ ] **Step B3: Commit the RED test** (with the `create_stays_in_lobby_test.dart` override): `test(home): Start the battle, Send challenge and Find an opponent on a Full table must ask for the screen, camera and microphone in the click before any call, keep the form and name what is missing when one is refused, ask once however often they are pressed, never prompt a guest, and say FULL_TABLE_HELD in its own words (EG-639)`
- [ ] **Step B4: Implement**, then run build_runner.
- [ ] **Step B5: Run.** `flutter test test/features/create_game test/features/recording`. Expect PASS. Then run the gate.
- [ ] **Step B6: Commit**: `feat(home): Start the battle, Send challenge and Find an opponent on a Full table ask for the whole screen, the camera and the microphone in the click and declare what the browser can share — a refusal makes no call and says which source is missing and how to allow it, and a table already held is refused in its own words (EG-639)`

### Task 7: A Full search declares the screen, holds the grant, and stops when the screen does

**Files:**
- Modify: `lib/src/features/matchmaking/application/providers.dart:103-111` (`start` returns `Future<bool>`, true when the search started)
- Modify: `lib/src/features/matchmaking/presentation/pages/matchmaking_page.dart` (`_useAutoStart` 109-146, `_useMatchedRedirect` 151-172, `leave` 69-77, `_Failed` takes the error, listens to `captureWithdrawnProvider`)
- Modify: `lib/src/features/matchmaking/i18n/matchmaking_en.i18n.json` (`errors.captureNeeded`: "Start a recorded search from the form — it asks for your camera, microphone and screen first.")
- Modify: `test/features/matchmaking/matchmaking_page_lifecycle_test.dart` (override `newGameDraftProvider` with an Off draft, so these keep testing the request lifecycle)
- Test: `test/features/matchmaking/matchmaking_capture_test.dart`

**Interfaces:**
- Consumes: `captureGrantProvider` (`holdFor`, `abandon`, `releaseSearch`) and `captureWithdrawnProvider` (Task 2). `MatchmakingController.start(draft, screenCapable:)` (Task 4). `fullTableHeldText` (Task 6, Part A).
- Produces: `Future<bool> MatchmakingController.start(Game draft, {bool? screenCapable})`.

What happens on the page:

- **Auto-start.** The notifier is captured into a local before the request.
  - A Full draft with no grant, or with a grant whose seat is not pending, sends the player home with `AppSnack.error(captureNeeded)` and no search.
  - Otherwise `start(draft, screenCapable: grant.isScreenCapable)`. On `true` it calls `holdFor(.searching())`, and on `false` it calls `abandon()`. Both run on the captured notifier, so they complete after the page is gone.
  - An Off draft calls `start(draft)` with `screenCapable` null and touches no grant.
  - The page is left before a search was started (the player backs out while it still shows `_Connecting`): the effect's cleanup calls `abandon()` on the captured notifier when `hasStarted` is still false, so a grant asked in the Find an opponent click does not keep the camera, microphone and screen open with no seat.
  - A reload that lands in an already active search starts nothing, as today, and holds nothing. Its matched game runs into the lapse rule unless plan 4's return-to-the-game re-ask is answered.
- **Matched redirect.** `holdFor(.seated(gameId))` runs before `GameRoute(gameId).go`, only when the grant is held for `searching()`. With nothing held (a reload), it is not called.
- **Leave.** A successful cancel calls `releaseSearch()`.
- **`_Failed`.** It shows `fullTableHeldText(context, error) ?? l10n.failed`.
- **Withdrawal.** `ref.listen(captureWithdrawnProvider)` sends the page home on `CaptureWithdrawal.search`. The toast itself is the shell's (Task 11).

- [ ] **Step 1: Write the failing tests** (a `GoRouter` with `/` and `/play`, a fake matchmaking repository recording `screenCapable`, `FakeCaptureDevices`, and a Full draft with the grant requested first through the container)

```dart
testWidgets('a Full search declares the screen and holds the grant for the search')  // startSearch(screenCapable: true); grant.seat == searching()
testWidgets('a Full draft that reached the search without a grant goes home and says why')  // no prior request → startSearch never called; location '/'; captureNeeded visible
testWidgets('a search the server refused lets the pending grant go')       // startSearch always throws → tracks stopped; state null
testWidgets('FULL_TABLE_HELD on the search is said in its own words')       // startSearch always throws fullTableHeldError() → fullTableHeld visible
testWidgets("a matched search hands the grant to its game")                 // push matched(gameId 'g5') → grant.seat == seated('g5')
testWidgets('leaving the search lets the grant go')                         // tap cancel → tracks stopped
testWidgets('a search whose screen share stopped goes home')                // devices.endScreen() → location '/'
testWidgets('leaving before the search starts lets the pending grant go')   // current() held on a Completer; go('/') before it answers → tracks stopped; startSearch never called
testWidgets('an Off search declares nothing and holds nothing')             // Off draft → startSearch(screenCapable: null); asked empty; grant null
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/matchmaking`
- [ ] **Step 3: Commit the RED test**: `test(matchmaking): a Full search must declare the screen the player granted from the form, hold that grant while it searches and hand it to the matched game, let it go when the search is refused or left, go home when the screen share stops, and never start without a grant (EG-639)`
- [ ] **Step 4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step 5: Run. Expect PASS.** Then run the gate.
- [ ] **Step 6: Commit**: `feat(matchmaking): a Full search declares the screen granted in the Find an opponent click and holds that grant until the matched game takes it — a refused or abandoned search lets it go, a stopped screen share ends the search, and a recorded search reached without a grant sends the player back to the form (EG-639)`

### Task 8: Join on a Rec row asks first, and a second Full table is refused (GR-PRES-18)

**Files:**
- Modify: `lib/src/features/lobby/presentation/widgets/lobby_board.dart:188-206` (`join(LobbyRow row)`, and a `useRef<bool>` busy flag beside it), `:388,398` (the two `onJoin: join` call sites), `:1030` (`_LobbyCardList._onJoin` → `ValueChanged<LobbyRow>`)
- Modify: `lib/src/features/lobby/presentation/widgets/lobby_table.dart:90,231,337` and `lobby_game_card.dart:34,141` (`ValueChanged<LobbyRow>`, `_onJoin(_game)`)
- Modify: `docs/game-rules.md` (GR-PRES-18 row after GR-PRES-16; in Step 7 the GR-PRES-17 row before it), `CLAUDE.md:71` (Step 7: "the same 96" → "the same 98")
- Test: `test/features/lobby/lobby_join_capture_test.dart` (`@Tags(['game-rules'])` + `library;` header as in `test/app/router/lock_gate_test.dart`)

**Interfaces:**
- Consumes: `seat()` (Task 2), `LobbyController.acceptGame(id, screenCapable:)` (Task 4), `captureRefusalText`/`fullTableHeldText` (Task 6, Part A).

`join(row)` keeps the guest redirect first. A press while a join is in flight returns at once (the busy flag is set before `seat()` and cleared in `finally` behind `context.mounted`); today's `join` has no guard at all, and the picker can be open for as long as the player takes. It then calls `seat(isRecordable: row.rec, call: (cap) => ref.read(lobbyControllerProvider.notifier).acceptGame(row.id, screenCapable: cap), seatOf: (_) => .seated(row.id))`.

- `CaptureSeatRefused` gives `AppSnack.error(captureRefusalText(…))`, with no call made and the row left in place.
- An error gives `fullTableHeldText ?? joinError`.
- Success navigates to `/${row.id}` as now.

The new GR row takes its rule text **verbatim** from `playchess2earn-back/docs/game-rules.md` GR-PRES-18, which plan 2 adds. If the back's row is not there yet, stop and ask; the back owns the wording. Format: `| GR-PRES-18 | <back wording> | test/features/lobby/lobby_join_capture_test.dart | `a second recorded seat is refused in its own words and nothing is seated` |`.

- [ ] **Step 1: Write the failing tests** (the `_pump` from `test/features/lobby/guest_join_test.dart`, whose `currentUserProvider` override is a guest, given a signed-in user instead; one Rec row `g0` and one Off row `g1`, a repository fake recording `acceptGame(id, screenCapable)`, and `FakeCaptureDevices`. Press Join through `E2eKeys.lobbyJoin(nickname)`, as that file does)

```dart
testWidgets('Join on a Rec row asks first and declares the screen')        // accepted == [('g0', true)]; location '/g0'; grant.seat == seated('g0')
testWidgets('Join on an Off row asks for nothing')                         // asked empty; accepted == [('g1', null)]
testWidgets('a refused source makes no call and leaves the row')           // camera refused → accepted empty; requires(sources: 'camera') visible; row 'g0' still shown
testWidgets('GR-PRES-18: a second recorded seat is refused in its own words and nothing is seated')  // acceptGame always throws fullTableHeldError() → fullTableHeld visible; location '/'; tracks stopped
testWidgets('while a Full table is held, Join on another Rec row is refused before any prompt or call')  // holdFor(waiting('mine')) first → asked unchanged; accepted empty; fullTableHeld visible; held grant untouched  (Review Focus 2)
testWidgets('a guest pressing Join on a Rec row goes to sign-in without a prompt')  // signed out → asked empty  (Review Focus 4)
testWidgets('a second Join while the picker is open asks once and accepts once')    // screenGate; tap Join on g0 twice; complete → asked.length == 3; accepted.length == 1  (Review Focus 1)
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/lobby/lobby_join_capture_test.dart test/game_rules_contract_test.dart`
- [ ] **Step 3: Commit the RED test** together with the `docs/game-rules.md` row: `test(lobby): Join on a Rec row must ask for the screen, camera and microphone in the click before the accept and declare the screen, a refusal must leave the row and make no call, and a second recorded seat must be refused in its own words with nothing seated (GR-PRES-18) (EG-639)`
- [ ] **Step 4: Implement.**
- [ ] **Step 5: Run.** `flutter test test/features/lobby && flutter test --tags game-rules`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(lobby): Join on a Rec row asks for the whole screen, the camera and the microphone in the click before taking the seat and declares what the browser can share, a refusal leaves the row where it was with no request made, and a player who already holds a recorded table is told so in its own words (EG-639)`
- [ ] **Step 7: Keep the two rule tables on the same ids.** Plan 2 allocated GR-PRES-17 and GR-PRES-18 in the back's copy and its CLAUDE.md now says 98. Add the GR-PRES-17 row **verbatim** from `playchess2earn-back/docs/game-rules.md`, before GR-PRES-18, with `—` in both test columns (pinned on the server only until plan 4 names its front test), and change `CLAUDE.md:71` "the same 96" to "the same 98". Run `flutter test test/game_rules_contract_test.dart`. Commit both files, staged by path: `docs(game): the client's rule table carries GR-PRES-17 too, pinned on the server until the in-game lapse lands here, so both copies hold the same 98 ids again (EG-639)`

### Task 9: Accepting a recorded challenge from the bell or the profile asks first

**Files:**
- Modify: `lib/src/features/notifications/application/providers.dart:122-131,253-273` (`acceptRecordedChallenge`; `_optimistic` gains `bool isFailureRethrown = false`)
- Modify: `lib/src/features/notifications/presentation/widgets/notification_tile.dart:565-610` (`_NotificationFooter` accept)
- Modify: `lib/src/features/notifications/i18n/notifications_en.i18n.json` (`notificationTile.acceptError`: "Couldn't accept — the challenge may have been withdrawn.")
- Modify: `lib/src/features/user/presentation/profile/widgets/overview_rail.dart:548-560` (`_ChallengeItem.accept`)
- Test: `test/features/notifications/notification_tile_capture_test.dart`, `test/features/user/challenges_card_capture_test.dart`

**Interfaces:**
- Consumes: `seat()`, `acceptLobbyGame(ref, id, screenCapable:)` and `IncomingChallengesController.accept(challenge, screenCapable:)` (Tasks 2 and 4), and the texts from Task 6, Part A.
- Produces: `Future<void> NotificationsController.acceptRecordedChallenge(Notification notification, {bool? screenCapable})`. It removes the tile optimistically and accepts through `acceptLobbyGame` (the back's `/notification/{id}/accept` takes no `screenCapable`, while `PUT /lobby/{id}/accept` does and deletes the invite itself). On success it refreshes the incoming challenges. On failure it rolls back and rethrows.

**Bell.** An invite with `lobbyGame?.recordable == true` goes through `seat(isRecordable: true, call: (cap) => ref.read(notificationsControllerProvider.notifier).acceptRecordedChallenge(_notification, screenCapable: cap), seatOf: (_) => .seated(gameId))`, with `gameId` read from `_notification.lobbyGame!.id` before the press's first await.

- **Capture `GoRouter.of(context)`, `AppSnack.of(context)` and the `t` strings before the first await, and navigate and toast through those.** The accept removes the tile optimistically before the request, so a real request lets a frame pass with the tile gone: `context.mounted` is then false and today's `context.go('/$gameId')` never runs. A fake that answers in a microtask hides this, which is why one test below holds the accept on a `Completer` and pumps a frame first.
- `_NotificationFooter` becomes a `HookConsumerWidget` with a `useRef<bool>` busy flag, so a second Accept while the picker is open does nothing.
- A refusal shows its text through `AppSnack.error` and the tile stays.
- An error shows `fullTableHeldText ?? acceptError` and nothing navigates.
- Success navigates as now, through the captured router.
- An unrecorded invite keeps the current path.

**Profile.** `_ChallengeItem` becomes a `HookConsumerWidget` with the same busy flag. `_ChallengeItem.accept` calls `seat(isRecordable: challenge.recordable, call: (cap) => ref.read(incomingChallengesControllerProvider.notifier).accept(challenge, screenCapable: cap), seatOf: (game) => .seated(game.id))`. A refusal goes through the existing snack; an error shows `fullTableHeldText ?? challengeUnavailable`.

- [ ] **Step 1: Write the failing tests** (the `_pump` and `_RecordingRepository` in `test/features/notifications/notification_tile_test.dart` as the template; `lobbyRepositoryProvider` faked to record `acceptGame(id, screenCapable)`; the profile test pumps `ChallengesCard`)

```dart
testWidgets('accepting a recorded invite asks first, accepts through the lobby with the screen declared and opens the board')  // accepted == [('g3', true)]; location '/g3'
testWidgets('the board opens even though the accepted tile left the bell mid-request')  // acceptGame held on a Completer; pump a frame (tile gone); complete → location '/g3'
testWidgets('a second Accept while the picker is open asks once and accepts once')     // screenGate; tap Accept twice → asked.length == 3; accepted.length == 1  (Review Focus 1)
testWidgets('a refused source keeps the invite in the bell and accepts nothing')     // tile still shown; accepted empty
testWidgets('an unrecorded invite is accepted as before')                            // notifications repo accept called; asked empty
testWidgets('accepting a recorded challenge from the profile asks first and declares the screen')
testWidgets('a refused source keeps the challenge on the profile and accepts nothing')
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/notifications test/features/user`
- [ ] **Step 3: Commit the RED test**: `test(notifications): accepting a recorded challenge from the bell or the profile must ask for the screen, camera and microphone in the click before the accept, declare the screen, and keep the challenge offered when a source is refused (EG-639)`
- [ ] **Step 4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step 5: Run. Expect PASS.** Then run the gate.
- [ ] **Step 6: Commit**: `feat(notifications): a recorded challenge accepted from the bell or the profile asks for the whole screen, the camera and the microphone in that click and accepts through the lobby with the screen declared, and a refusal leaves the challenge where it was (EG-639)`

### Task 10: The waiting room reads the grant — Screen capture allowed, Share again, and nothing turned on for Off

**Files:**
- Modify: `lib/src/features/game/presentation/blocks/waiting_room_block.dart:323-396` (`_RowState` and `_Readiness`; `_RowState.checking` goes, since nothing is probed any more)
- Modify: `lib/src/features/game/presentation/blocks/info_bar_block.dart:1440-1488` (`_SeatStatusTag`)
- Modify: `lib/src/features/game/application/providers.dart:117-126` (`cancelWaitingGameUseCase`: after `cancelLobbyGame`, `releaseCaptureFor(ref, gameId)`)
- Modify: `lib/src/features/game/i18n/game_en.i18n.json`. In `waitingRoom`: keep `cameraReady`; add `screenReady` ("Screen capture allowed"), `screenUnavailable` ("This device can't share a screen — camera and mic only"), `captureMissing` ("Camera, mic and screen aren't shared"), `captureMissingNoScreen` ("Camera and mic aren't shared"), `captureMissingHint` ("A reload let them go. Share again before an opponent sits down, or the game will be lost.") and `shareAgain` ("Share again to stay in the lobby"); remove `cameraChecking`, `cameraDenied`, `cameraDeniedHint` and `cameraRetry`. In `infoBar`: add `notShared` ("not shared"); remove `checkingCamera` and `noCamera`.
- Delete: `lib/src/features/recording/application/media_readiness.dart`, `lib/src/features/recording/domain/entities/media_readiness.dart`, `lib/src/features/recording/domain/usecases/probe_media_devices_use_case.dart`, `test/features/recording/media_readiness_test.dart`
- Modify: `lib/src/features/recording/application/providers.dart` (remove `probeMediaDevicesUseCase`), `lib/src/features/recording/integration/media_adapter.dart` (drop the readiness exports; keep `MutedPlayers` and `VideoHidden`)
- Test: `test/features/game/waiting_room_test.dart` (the readiness group and `_StubProbe` replaced), `test/features/game/seat_status_test.dart` (rewritten likewise), `test/features/game/cancel_releases_capture_test.dart`

**Interfaces:**
- Consumes: `captureGrantProvider` (`request`, `holdFor`) and `isScreenCaptureSupportedProvider` (Task 2), `releaseCaptureFor` and `captureRefusalText` (Task 6, Part A).

A grant is "held for this table" when its seat is `waiting(gameId)` or `seated(gameId)`.

On a Full table (`gameState.lobbyGame?.recordable == true`):

- With a grant held, the rows show `cameraReady` (ok), then `screenReady` (ok) or, without a screen, `screenUnavailable` (info).
- With nothing held, one denied row shows `captureMissing`, or `captureMissingNoScreen` where `!isScreenCaptureSupported`. It carries `captureMissingHint` and the action `shareAgain`. The action calls `request()` in its click: `granted` → `holdFor(.waiting(gameId))`; `refused` → `AppSnack.error(captureRefusalText(…))`.
- `recordingReady` stays.

On an Off table, only the `recordingOff` info row is shown, with no device rows and no device opened. The spectators row is unchanged.

The seat tag shows `ready` (green) for a Full seat with a grant held, `notShared` (red) for a Full seat without one, and no tag for an Off seat. It is drawn only while the table waits (`_phase == .waiting` at both call sites), so a grant forgotten by `handOver` once the game starts never reads as "not shared". With no hook left in it, `_SeatStatusTag` becomes a `ConsumerWidget`. After this task `grep -rn --exclude='*.g.dart' --exclude='*.freezed.dart' "checkingCamera\|cameraRetry\|MediaReadiness\|probeMediaDevices" lib test` returns nothing (generated files are rewritten by build_runner and slang, and are not staged anyway).

- [ ] **Step 1: Write the failing tests** (`waiting_room_test.dart`'s `_pump`, overriding `captureDevicesRepositoryProvider` instead of the probe; "held" means the grant was requested and `holdFor(.waiting(_gameId))` called on the container before the pump)

```dart
testWidgets('a Full table whose grant is held says camera & mic ready and screen capture allowed')  // cameraReady + screenReady, both green
testWidgets('a Full table on a device without a screen says the screen cannot be shared')          // isScreenCaptureSupported false → screenUnavailable
testWidgets('a Full table after a reload offers to share again')                                   // nothing held → captureMissing, captureMissingHint, shareAgain; red icon
testWidgets('sharing again asks in the click and holds the grant for this table')                  // tap shareAgain → asked == [screen, camera, microphone]; grant.seat == waiting(_gameId); rows flip to ready
testWidgets('sharing again refused says which source and how')                                     // camera refused → requires(sources: 'camera') visible; shareAgain still shown
testWidgets('an Off table never turns a device on')                                                // recordable false → asked empty; recordingOff; no camera/screen rows
// seat_status_test.dart
testWidgets('a Full seat whose grant is held reads ready')
testWidgets('a Full seat without a grant reads not shared')
testWidgets('an Off seat carries no readiness tag')
// cancel_releases_capture_test.dart
test('cancelling your own waiting table lets its grant go')        // holdFor(waiting('g1')); container.read(cancelWaitingGameUseCaseProvider)('g1') (not a family) → tracks stopped; state null
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/game/waiting_room_test.dart test/features/game/seat_status_test.dart test/features/game/cancel_releases_capture_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(game): the waiting room of a Full table must read the held grant — camera & mic ready and screen capture allowed, or a Share again that asks in its click after a reload — must never open a device for an Off table, and cancelling your own table must let its grant go (EG-639)`
- [ ] **Step 4: Implement and delete** the listed files, then run `dart run slang` and build_runner.
- [ ] **Step 5: Run.** `flutter test test/features/game test/features/recording`. Expect PASS. Then run the grep above and the gate.
- [ ] **Step 6: Commit**: `feat(game): the waiting room of a Full table shows what the creator granted — camera & mic ready and screen capture allowed, or camera and mic only where no screen can be shared — offers Share again to stay in the lobby after a reload, opens no device at all for an Off table, and cancelling your own table lets its capture go (EG-639)`

### Task 11: The creator is told why their game left the lobby

**Files:**
- Create: `lib/src/features/recording/presentation/widgets/capture_withdrawn_notice.dart`
- Modify: `lib/src/features/recording/integration/widgets.dart` (export it)
- Modify: `lib/src/features/shell/presentation/widgets/main_scaffold.dart:215` (`Stack(children: [child, const FairPlayRefundToast(), const CaptureWithdrawnNotice()])`)
- Test: `test/features/recording/capture_withdrawn_notice_test.dart`

**Interfaces:**
- Consumes: `captureWithdrawnProvider` (Task 2) and the `capture.withdrawn*` copy (Task 6, Part A).
- Produces: `class CaptureWithdrawnNotice extends ConsumerWidget`. It renders `SizedBox.shrink()`. It reacts in `ref.listen(captureWithdrawnProvider, …)`, never as a side effect of `build`: on a non-null withdrawal the listener shows `AppSnack.of(context).error(...)` with `withdrawnGame` or `withdrawnSearch`, invalidates `walletBalanceProvider` (through `wallet/integration/providers.dart`) for a lobby game, since the cancel refunded the stake and the balance pill would stay stale, then calls `clear()`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('a withdrawn lobby game is announced once and the notice cleared')   // announce(lobbyGame) → withdrawnGame visible; captureWithdrawnProvider null after
testWidgets('a stopped search is announced in its own words')                    // announce(search) → withdrawnSearch visible
testWidgets('a withdrawn lobby game refreshes the balance')                       // walletBalanceProvider override counting builds → built again after announce(lobbyGame)
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/recording/capture_withdrawn_notice_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(recording): a creator whose waiting game or search was withdrawn because the screen share stopped must be told why, once (EG-639)`
- [ ] **Step 4: Implement.**
- [ ] **Step 5: Run. Expect PASS**, then run the whole suite: `flutter test && (cd packages/pc2e_responsive && flutter test)`. Then run the gate.
- [ ] **Step 6: Commit**: `feat(shell): a creator whose screen share stopped while waiting is told, wherever they are in the app, that the game left the lobby and the stake is back in their balance, or that their search was stopped (EG-639)`

### Task 12: Prove it in a real browser (owner) and check the recording

No code unless a check fails. A failure becomes a `fix(…)` with its own RED test before it. Only a person can click through the screen picker.

- [ ] **Step 1: Run the web client against plan 2's back.** `dart run tool/gen_config.dart dev && flutter run -d chrome`, then `git checkout -- lib/app_config.dart`.
- [ ] **Step 2: Chrome, account A, Start the battle with Full.** The picker opens in the click. Picking a tab gives "Share your entire screen, not a tab or a window" and no game. Picking Entire screen brings the camera and microphone prompts, and the game is created. Allowing nothing names all three sources with the site-settings hint.
- [ ] **Step 3: While waiting, press Chrome's "Stop sharing".** The row leaves the lobby, the stake returns and the toast appears. Create again, reload, and the waiting room offers Share again, which works in its click.
- [ ] **Step 4: Account B (second profile), Join on A's Rec row.** It asks first, and the board opens. Run `lk room participants list <gameId>` or the LiveKit dashboard: each player publishes camera, microphone and `screen_share`. The server's poll (plan 2) sees every required source live.
- [ ] **Step 5: Finish the round and check the egress MP4** in the `pc2e-recordings` MinIO bucket (production's route per plan 1 Task 6). Both screens are composited. Note in EG-639 whether a 1080p grid keeps a screen readable (spec *Known limitations*).
- [ ] **Step 6: Capability.** Check Safari, Firefox and a phone browser: Full shows two glyphs exactly where `getDisplayMedia` or `displaySurface` is missing, and that device's create declares `screenCapable=false`.
- [ ] **Step 7: E2E.** `bash tool/e2e_web.sh -t patrol_test/web/first_game_test.dart` (the script takes the file through `-t`; it is also the default target). Black (`playchess2earn-back/e2e/black.js:216`) posts `recordable: false`, so white's Join is an Off join and must still open the board with no prompt: this run is the regression check that Off seating is untouched. A Full join is not covered by any Patrol test. If one is wanted, it needs a Full fixture from the back and Chrome launched with `--use-fake-ui-for-media-stream --use-fake-device-for-media-stream --auto-select-desktop-capture-source="Entire screen"`. Record in EG-639 that it is not covered yet.

---

**Deploy:** after plan 2's back is live, and before the back's `LOBBY_RECORDING_ENFORCE_UNDECLARED=true` cutover. Put commit links in EG-639. Things to tell plan 4's author:

- The rematch-room and return-to-the-game-page screen re-ask (*Verified in livekit_client 2.8.0*).
- `RecModeChip`'s stale doc comment.
- The GR-PRES-17 row is already in the front's `docs/game-rules.md` (Task 8, Step 7) with `—` in both test columns. Plan 4 replaces them with its tagged test in the same commit as that test, and does not add a second row.
- The client forgets a grant at `handOver`, so from then on only the server's 409 stops a second Full seat (Global Constraints).
- A creator whose game started while they were away from the lobby still holds the grant until they open the board. `handOver` then publishes it.
