# Capture In Game Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Full (recordable) game in progress shows what it captures and holds each player to it. The REC chip draws screen, microphone and camera. A lapse the server announces (`wcd`/`bcd`) shows the lapsing player a red "Restore your screen sharing" banner, with a countdown and a Share again that re-asks inside its click and republishes. The opponent is told "Your opponent's recording stopped". A game lost that way reads as `captureLost`. Opening a player's tile shows their screen large with the camera beside it. Each player decides whether spectators see them, and the SFU enforces it.

**Architecture:** The game feature decodes the deadlines and draws the banners and the result copy. The recording feature owns everything LiveKit: a `RestoreCaptureUseCase` over plan 3's `CaptureDevicesRepository`, `RecordingRoom.restoreCapture()`, a `MissingCapture` provider that reads what this player is not publishing, a 2 s watch that unpublishes a screen switched to a tab or a window, a per-game `SpectatorAccess` choice applied with `LocalParticipant.setTrackSubscriptionPermissions` before the first publish, and the media viewer. Settings carries the `showToSpectators` default, which replaces the two record-by-default toggles. This is plan 4 of 4 for EG-639. It builds on plan 3, `docs/superpowers/plans/2026-10-29-capture-seating.md` (being executed: its Task 1 is in at `c725fd8a`), and on plan 2's back, `playchess2earn-back/docs/superpowers/plans/2026-10-29-capture-enforcement.md` (presence `wcd`/`bcd`, `CAPTURE_LOST`, `showToSpectators`, GR-PRES-17).

**Tech Stack:** Flutter 3.44.2 / Dart 3.12, Riverpod 3 (riverpod_generator), Freezed 3.2, auto_mappr 2.15, json_serializable, slang, shared_preferences, livekit_client 2.8.0 (flutter_webrtc 1.4.0 → dart_webrtc 1.8.1 on the web). Task 1 also uses Docker, `lk` (livekit-cli), livekit-client JS, ffmpeg and the back's compose stack (livekit-server and egress v1.12.0).

**Spec:** `docs/superpowers/specs/2026-10-29-fair-play-capture-design.md`. The sections that apply are *In the game*, *Spectators*, *A lapse*, *What counts as a screen* (its mid-game switch to a tab) and *Consent* (the onboarding step). *Off games* stays out of scope. The EG-639 back↔front contract applies through items 5, 6, 8 and 10.

## Global Constraints

- Claim EG-639 (assignee + In Progress) before the first edit. Work in a git worktree (superpowers:using-git-worktrees), because the checkout is shared.
- Read `.claude/skills/dart-style/SKILL.md` before the first `.dart` edit.
- **Plan 3 must be complete before Task 2 starts.** This plan uses plan 3's names as they are in the code: `CaptureSource`, `CaptureRefusal`, `CaptureDevicesRepository` (`captureScreen`, `openCamera`, `openMicrophone`, `whenEnded`), `captureDevicesRepositoryProvider`, `isScreenCaptureSupportedProvider`, `publishPlayerMedia`, `captureRefusalText` (`recording/integration/capture_adapter.dart`), `FakeCaptureDevices`, `fakeVideoTrack` and `fakeAudioTrack` (`test/support/fake_capture.dart`). If a name differs from this list, follow the code and note the difference in the task's review.
- **Plans 3 and 4 ship in one front deploy, after plan 2's back.** Plan 3 alone publishes each player's whole screen to every spectator, anonymous ones included. Task 10 closes that. If Task 1 fails, see its fallback before deploying anything.
- Full ≡ `recordable == true`. Nothing in this plan runs for an Off game: there is no room, no chip channel lights up, no banner shows and no switch appears.
- Wire names, exactly: `"wcd": Long?` and `"bcd": Long?` (epoch ms) on `/topic/game/{id}/presence`; `"cr": "CAPTURE_LOST"` → `GameConclusionReason.captureLost`; settings `"showToSpectators": Boolean`, default false. A player's LiveKit identity is `player-{userId}`, and a spectator's is `spectator-xxxxxx` (`LiveKitService.createToken`).
- Spec copy, verbatim: "Restore your screen sharing", "Your opponent's recording stopped", "Spectators can see me", "This player keeps their video private".
- **The server decides a lapse; the client never does** (spec anti-goal). The countdown runs only from `wcd`/`bcd`. The client's own view of what it is not publishing (Task 7's `MissingCapture`) only shows the banner earlier, with no countdown.
- **The Share again click asks for the screen first, before any `await`**, as plan 3's grant does. `getDisplayMedia` needs the click's user activation.
- **Spectator access:** with the switch off, `setTrackSubscriptionPermissions(allParticipantsAllowed: false, trackPermissions: [the remote identities starting with "player-"])`. With it on, `allParticipantsAllowed: true`. It is set after `room.connect` and before the first publish, and again on every flip, every `ParticipantConnectedEvent` and every `RoomReconnectedEvent`. It never limits the opponent or the recorder.
- **The in-game switch is per game, kept on this device.** Only the last game's choice is stored. The settings field is the default a new game starts from. This is the writer's call under the spec's *Left to the builder*: a flip made once for one game must not quietly expose the player in every later game.
- GR-PRES-18's row and front test are plan 3's (its Task 8), and this plan does not touch them. GR-PRES-17's row is already in `docs/game-rules.md` from plan 3's Task 8, Step 7, with `—` in both test columns. Task 7 fills those columns and adds no second row. The rule text stays the back's wording, verbatim.
- i18n goes through the slang CLI: edit the `*_en.i18n.json` file beside the feature, then run `dart run slang`. After any `@riverpod`, `@freezed`, `@JsonKey` or `@AutoMappr` edit, run `dart run build_runner build --delete-conflicting-outputs`. Generated files are gitignored and never staged.
- Before every commit: `dart format --output=none --set-exit-if-changed lib test tool packages/pc2e_responsive packages/pc2e_ui_kit && flutter analyze && bash tool/check_feature_boundaries.sh`. A RED test commit may fail `flutter analyze` (its types do not exist yet), but it must pass format and boundaries.
- Every code task ends with a RED `test(scope): … must … (EG-639)` commit followed by the `feat`/`fix` commit that greens it. Subjects are one English sentence in present tense with a lowercase start, saying what is now true. Never add `Co-Authored-By`. Stage by explicit path, never `git add -A`. Never use `--no-verify`.
- Test traps from CLAUDE.md apply. A fake behind a provider read fails persistently. Pump `16 ms` after an invalidate. Each `pumpWidget` into a reused scope gets a `UniqueKey()`. Call `SharedPreferences.setMockInitialValues({})` in `setUp` wherever `SpectatorAccess` builds. A GR test name holds no apostrophe, because `test/game_rules_contract_test.dart` reads names between matching quotes. `pumpGamePage` over a recordable game needs `room: await roomOutsideFakeClock(tester)` (`test/features/game/support/game_page_harness.dart`), or the camera tiles reach for a real room.
- Fakes of livekit's wide classes (`LocalParticipant`, `LocalTrackPublication`, `RemoteParticipant`, `RemoteTrackPublication`) are `extends Fake implements …` (`package:flutter_test`), as `test/features/game/compact_controls_test.dart` fakes its repository. A bare `implements` would have to override every member of the SDK class.
- Cross-feature exports follow CLAUDE.md: a provider or notifier goes out through the feature's `integration/providers.dart` (plan 3 created `recording/integration/providers.dart`), a function through a `*_adapter.dart`. `recording/integration/media_adapter.dart` exporting providers is older code; do not add to it.
- Booleans are named `is…`/`has…` (dart-style rule 11). The wire key `showToSpectators` keeps its spelling through `@JsonKey(name:)`; the Dart field is `isShownToSpectators`.
- A use-case provider `ref.watch`es its repository (CLAUDE.md trap). `game_layout_controller.dart`, which Task 10 copies the shape of, still uses `ref.read` there; do not copy that line.

### Verified in livekit_client 2.8.0 (pub cache), not assumed

- `LocalParticipant.setTrackSubscriptionPermissions({required bool allParticipantsAllowed, List<ParticipantTrackPermission> trackPermissions = const []})` sends only while the engine is connected (`participant/local.dart:874-892`). The room re-sends it itself on `EngineResumedEvent` (`core/room.dart:500-505`). `ParticipantTrackPermission(String participantIdentity, bool allTracksAllowed, List<String>? allowedTrackSids)` is positional.
- On a subscriber, a denied track's `RemoteTrackPublication.subscriptionAllowed` is false and `subscriptionState` is `notAllowed` (`publication/remote.dart:86-98`). The room emits `TrackSubscriptionPermissionChangedEvent`, and every `RoomEvent` calls `notifyListeners` on the room (`core/room.dart:176-177`), so `useListenable(room)` rebuilds.
- When the browser ends a published track (Stop sharing, an unplugged device, a revoked permission), the SDK's own `TrackEndedEvent` listener calls `removePublishedTrack` (`participant/local.dart:245-248`, `:529-532`). A lost source is therefore **unpublished**, not muted, and the server's poll sees it missing.
- `Participant.getTrackPublicationBySource(TrackSource)` and `LocalTrackPublication.unmute()` exist. `VideoTrackRenderer(track, {VideoViewFit fit = VideoViewFit.contain})`.
- Spectators join hidden (`Hidden(!isPlayer)`), and the egress recorder is hidden too, so a player's `room.remoteParticipants` holds only the opponent.
- `ScreenShareCaptureOptions` has no `surfaceSwitching`, and `LocalTrack.createStream` builds the top-level `getDisplayMedia` options itself (`track/local/local.dart:245-273`). Chrome's "Share this tab instead" therefore cannot be switched off from here, and Task 6 detects the switch instead.

## Review Focus

1. A rematch round after a round lost to a lapse, where the presence frame the client last saw still carries the old `wcd`. The new round must show no "settling…" banner. A deadline more than 10 s gone is ignored (pinned in Task 7).
2. The page is reloaded mid-game, or a rematch opens a new room: nothing is held, and the room publishes camera and microphone only. The player sees "Restore your screen sharing" with Share again before the server's countdown starts (pinned in Task 7).
3. Share again is pressed twice while the browser's picker is still open. That means one picker and one publish (pinned in Task 7).
4. Share again brings the screen back while the camera is still refused. The screen is published anyway, and the message names the camera (pinned in Task 5).
5. The opponent joins the room after the player went private, or reconnects. They still see the player, because the permissions name `player-…` identities and are set again on `ParticipantConnectedEvent` and `RoomReconnectedEvent`. A `spectator-…` identity never gets in (pinned in Task 10 Part B).

---

### Task 1: Prove Room Composite egress still records a publisher who set subscription permissions

No code is committed. This task gates the spectator part: Task 9 Part B, Task 10 and Task 11. LiveKit's server source exempts recorder participants from track permissions (`IsParticipantExemptFromTrackPermissionsRestrictions` in livekit-server's `pkg/rtc`), so the expected answer is yes. That source is not in either repo, so this task proves it on the images compose pins: `livekit/livekit-server` and `livekit/egress` `v1.12.0` (`playchess2earn-back/docker-compose.yml:473,520`).

- [ ] **Step 1: Start the stack** from `playchess2earn-back`: `docker compose up -d redis livekit egress minio minio-init`. Install `lk` with `brew install livekit-cli`. Export `LIVEKIT_URL=http://localhost:7880`, `LIVEKIT_API_KEY=devkey` and `LIVEKIT_API_SECRET=devsecret-pc2e-local-only-do-not-use-in-prod`. If the page later cannot reach media, restart livekit with `LIVEKIT_USE_EXTERNAL_IP=false`.
- [ ] **Step 2: Mint three tokens** for room `eg639-spike`: `lk token create --join --room eg639-spike --identity <id> --valid-for 1h`, with `<id>` = `player-1`, `player-2` and `spectator-abc123`. If a flag differs in the installed version, check `lk token create --help`.
- [ ] **Step 3: Serve a throwaway page** from the scratchpad (`python3 -m http.server`). Load livekit-client JS from unpkg at an exact 2.x version (`npm view livekit-client version`). The page reads `?token=` and `?publish=1`, then calls `room.connect('ws://localhost:7880', token)`. With `publish=1` it does three things. It draws a magenta 640×360 canvas with a running clock. It calls `room.localParticipant.setTrackSubscriptionPermissions(false, [{ participantIdentity: 'player-2', allowAll: true }])`. Then it publishes `canvas.captureStream(10).getVideoTracks()[0]` with `source: Track.Source.ScreenShare`. On `RoomEvent.TrackSubscribed` and `RoomEvent.TrackSubscriptionPermissionChanged` it logs the event and its status to the console.
- [ ] **Step 4: Open three tabs** (Chrome, or the playwright MCP): `player-1` with `publish=1`, `player-2`, and `spectator-abc123`. Expected: `player-2` logs `TrackSubscribed`, and `spectator-abc123` logs `TrackSubscriptionPermissionChanged` with `not_allowed`. Without both of these, the permission was not in force and the run proves nothing.
- [ ] **Step 5: Record with egress.** Write `request.json` as `{"room_name":"eg639-spike","layout":"grid","file_outputs":[{"file_type":"MP4","filepath":"eg639-spike/{time}.mp4"}]}`. Run `lk egress start --type room-composite request.json`, wait 20 s, then run `lk egress stop --id <egress id>`. Copy the file out through the compose network, which `docker network ls --filter name=_default` names: `docker run --rm --network <net> -v "<scratchpad>:/out" --entrypoint sh minio/mc:latest -c "mc alias set local http://minio:9000 minioadmin minioadmin && mc cp --recursive local/pc2e-recordings/eg639-spike/ /out/"`.
- [ ] **Step 6: Judge the file.** `ffprobe -v error -show_streams <file>.mp4` must report a video stream of about 20 s. Run `ffmpeg -ss 10 -i <file>.mp4 -frames:v 1 frame.png` and look at it (the Read tool shows images). **PASS** means the grid shows the magenta canvas with its clock. **FAIL** means the publisher's tile is black or absent while `player-2` saw the track.
- [ ] **Step 7: Write the result** under this task (`Result: PASS|FAIL, 2026-…, livekit-server v1.12.0, egress v1.12.0`), with `frame.png`'s description, and as a comment on EG-639. Ask the owner whether production overrides `LIVEKIT_SERVER_VERSION` or `LIVEKIT_EGRESS_VERSION`. If it does, repeat Steps 1–6 on those versions. Commit the plan file alone: `docs(recording): Room Composite egress is shown to record a publisher who limits who may subscribe, on the LiveKit versions production runs, so a player can be hidden from spectators without losing the recording (EG-639)`. On a FAIL, the subject says the opposite and names the fallback.

**Result: PASS, 2026-10-29, livekit-server v1.12.0, egress v1.12.0** (livekit-client JS 2.22.4, `lk` 2.19.2).

- **The permission was in force.** `player-1` called `setTrackSubscriptionPermissions(false, [player-2 allowAll])` and then published the canvas as `screen_share`. `player-2` logged `TrackSubscribed` and played it at 640×360. From the moment `spectator-abc123` joined, the track's publication read `not_allowed` and stayed unsubscribed. That first update arrives during the join handshake, and the JS SDK emits room events only once it is connected, so no event was logged for it. A flip to `allParticipantsAllowed: true` and back logged `TrackSubscriptionPermissionChanged … not_allowed` on the spectator. Both sides held through the recording.
- **The recording.** The run was Room Composite with the grid layout and ended `EGRESS_COMPLETE`, stopped 20 s after `egress_active`. The MP4 holds a 24.8 s h264 1280×720 stream.
- **`frame.png`, at 10 s.** The magenta canvas fills the grid, with its clock at `T+233.6s` / `19:06:16`. At 20 s the clock reads `T+243.7s` / `19:06:26`, so the recorder received the live track and not a frozen frame. No black or missing tile.
- **Changes to Steps 1 and 5, none of which touch what the SFU enforces.**
  - MinIO can no longer be pulled anonymously: `quay.io/minio/minio` returns 401 and `minio/mc` is denied. On a machine with no cached image, the compose stack cannot record locally. Egress therefore ran with no S3 block and wrote to `/home/egress/eg639-spike/{time}.mp4` inside its container; the file was then copied out with `docker cp`. The plan's relative path resolves against `/` and fails with `mkdir /eg639-spike/: permission denied`.
  - With `use_external_ip: false`, livekit advertises only its container IP, which a macOS host browser cannot reach. It ran as the same image and config with `rtc.node_ip` set to the host's LAN IP, and egress joined through that hairpin.
- **Still open for the owner:** does the production host's `.env` set `LIVEKIT_SERVER_VERSION` or `LIVEKIT_EGRESS_VERSION`? The compose default and `.env.example` are both v1.12.0, and `docker-compose.prod.yml` does not override either image. If the answer is yes, repeat Steps 1–6 on those versions. This result is not yet on EG-639.

**Fallback if the result is FAIL.** Do not execute Task 9 Part B, Task 10 or Task 11. Do Task 9 Part A, which removes the two dead toggles either way. Open a follow-up ticket under epic EG-4: "spectator visibility through a server-side grant". It carries this task's evidence and the requirement to prove egress again the same way. Until it ships, players' screens would reach every spectator, so the front deploy of plans 3–4 waits. The one exception is the owner choosing the stopgap: the back mints spectator tokens with `CanSubscribe(false)` in `LiveKitService.createToken`, so spectators see no player video at all. Record the owner's choice in EG-639.

### Task 2: The presence frame's capture deadlines reach the game

**Files:**
- Modify: `lib/src/features/game/data/models/game_presence.dart:14-27`
- Modify: `lib/src/features/game/domain/entities/game_presence.dart:10-24`
- Modify: `lib/src/features/game/data/mappers/game_presence_mapper.dart:7-23`
- Create (test): `test/features/game/game_presence_frame_test.dart` (no presence-model test exists yet)

**Interfaces:**
- Produces:
  ```dart
  // GamePresenceModel
  @JsonKey(name: 'wcd') int? whiteCaptureDeadline,
  @JsonKey(name: 'bcd') int? blackCaptureDeadline,
  // GamePresence
  DateTime? whiteCaptureDeadline,
  DateTime? blackCaptureDeadline,
  /// When [side] forfeits for a lapsed capture (GR-PRES-17); null when none runs.
  DateTime? captureDeadline(GameSide side);
  // GamePresenceMapper — Field(…, custom:) beside forfeitDeadline's
  static DateTime? getWhiteCaptureDeadline(GamePresenceModel? source);
  static DateTime? getBlackCaptureDeadline(GamePresenceModel? source);
  ```
The entity's class doc gains a sentence: the capture deadlines are a second, independent clock, and the server never runs one while that side's disconnect window runs.

- [ ] **Step 1: Write the failing tests** (`gamePresenceModelToEntity(GamePresenceModel.fromJson(…))`)

```dart
test('a capture deadline on the frame reaches the presence')        // {'id':'g1','wcd':1790000030000} → whiteCaptureDeadline == DateTime.fromMillisecondsSinceEpoch(1790000030000); captureDeadline(.white) same; captureDeadline(.black) null
test('a frame without capture deadlines has none')                  // {'id':'g1'} → both null
test('a disconnect deadline and a capture deadline are told apart') // {'id':'g1','fd':1790000060000,'bcd':1790000030000} → forfeitDeadline 1790000060000; captureDeadline(.black) 1790000030000; captureDeadline(.white) null
```

- [ ] **Step 2: Run them. Expect FAIL.** Run: `flutter test test/features/game/game_presence_frame_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(game): the presence frame's wcd and bcd must reach the game as each side's capture deadline, apart from the disconnect deadline (EG-639)`
- [ ] **Step 4: Implement**, then run build_runner.
- [ ] **Step 5: Run. Expect PASS.** Then run the gate.
- [ ] **Step 6: Commit**: `feat(game): the presence frame's wcd and bcd now reach the game as the moment each side forfeits for a lapsed capture (EG-639)`

### Task 3: A game lost to a lapsed capture says so

**Files:**
- Modify: `lib/src/features/game/data/models/game.dart:27-39` (`CAPTURE_LOST`, last)
- Modify: `lib/src/features/game/domain/enums/game_conclusion_reason.dart` (`captureLost`, last, with a doc comment; the class doc's `concludedBy` paragraph names it with the voided rounds)
- Modify: `lib/src/features/game/data/mappers/game_mapper.dart:155-169` (one arm; `game_round_mapper.dart` shares this function)
- Modify: `lib/src/features/game/presentation/widgets/game_ending_text.dart:29-61`
- Modify: `lib/src/features/game/presentation/widgets/result_popup.dart:84-175`
- Modify: `lib/src/features/game/i18n/game_en.i18n.json` (`ending`, `result`)
- Test: `test/features/game/game_state_model_test.dart`, `test/features/game/game_ending_text_test.dart`, `test/features/game/result_popup_test.dart`

**Interfaces:**
- Produces: `GameConclusionReason.captureLost`, doc: "A required capture (camera, microphone or screen) stayed down past its 30-second lapse in a Full game (GR-PRES-17). A forfeit to the opponent, or a void: before both sides moved it names the lapsed player in `concludedBy`, and with both seats lapsed it names nobody."
- Copy:
  ```json
  "ending": {
    "youLostCapture": "Your recording stopped and wasn't restored in time",
    "opponentLostCapture": "{nickname}'s recording stopped and wasn't restored in time",
    "bothLostCapture": "Both recordings stopped — the round was voided"
  },
  "result": {
    "captureLostTitle": "Forfeit — recording stopped",
    "captureLostSubtitle": "Your camera, microphone or screen stayed off for the full 30 seconds · counted as a loss",
    "captureWonTitle": "You win — their recording stopped",
    "opponentCaptureLostSubtitle": "{opponent} didn't restore their recording within 30 seconds"
  }
  ```

The ending text gets two arms, placed beside `.disconnect`'s: `.captureLost when whose == null => bothLostCapture`, and `.captureLost => isMine ? youLostCapture : opponentLostCapture(nickname: other)`.

The result popup gets a new local, `isCaptureLost = isForfeit && reason == .captureLost`, and `isLostConnection` excludes it. A captureLost forfeit has three effects. The headline is `captureLostTitle` (lost) or `captureWonTitle` (won). The forfeit note is `captureLostSubtitle` or `opponentCaptureLostSubtitle(opponent:)`, which needs no grace window. The lost icon is `Icons.videocam_off_outlined` in the outcome's red. The dispute link stays: it is still a forfeit the loser may question.

- [ ] **Step 1: Write the failing tests**

```dart
// game_state_model_test.dart
test('a game lost to a lapsed capture reaches the state')   // stompGameStateModelToGameState(fromJson({'id':'g1','s':'FORFEIT','cr':'CAPTURE_LOST'})).conclusionReason == GameConclusionReason.captureLost
// game_ending_text_test.dart (its _state/_label helpers)
testWidgets('a lapsed capture says whose it was')           // forfeited, winner black, own white → youLostCapture; own black → opponentLostCapture(nickname: 'you'); spectator → opponentLostCapture(nickname: 'you')
testWidgets('a round voided by a lapsed capture names the player')  // aborted, captureLost, concludedBy 'qwerty56', own white → opponentLostCapture(nickname: 'qwerty56')
testWidgets('both recordings stopped voids and blames nobody')      // aborted, captureLost, concludedBy null → bothLostCapture
// result_popup_test.dart (its _finished/_pump)
testWidgets('a game lost to a lapsed capture says so, not a lost connection')  // forfeited, winner black, reason captureLost, disconnectGrace 60 s → captureLostTitle and captureLostSubtitle shown; forfeitTitle, forfeitSubtitle(grace: '1:00') and Icons.bolt findNothing; videocam_off_outlined red; dispute.link shown
testWidgets("a win on the opponent's lapsed capture says why")  // winner white (own white) → captureWonTitle; opponentCaptureLostSubtitle(opponent: 'qwerty56'); abandonmentTitle findsNothing
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/game/game_state_model_test.dart test/features/game/game_ending_text_test.dart test/features/game/result_popup_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(game): a game lost to a lapsed capture must say whose recording stopped, a void must name the lapsed player or nobody when both stopped, and the result card must not call it a lost connection (EG-639)`
- [ ] **Step 4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step 5: Run.** `flutter test test/features/game`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(game): CAPTURE_LOST is an ending of its own — the result card says the recording stopped and wasn't restored within 30 seconds rather than that a connection timed out, and a void names the player whose recording stopped, or nobody when both did (EG-639)`

### Task 4: The REC chip draws screen, microphone and camera

**Files:**
- Modify: `lib/src/features/recording/presentation/widgets/rec_mode_chip.dart` (whole: the channels, the thresholds, the tooltip, and a doc that drops "Screen capture is not among them")
- Modify: `lib/src/features/recording/presentation/widgets/recording_video_view.dart` (`_VideoPanelLayout` takes `isScreenCapable`; `_LiveVideo` reads `isScreenCaptureSupportedProvider`; `_LoadingVideoPanel` passes `true`)
- Modify: `lib/src/features/game/presentation/blocks/info_bar_block.dart:190-240` (`_CompactBar` reads `isScreenCaptureSupportedProvider` through `recording/integration/providers.dart` and passes it down), `:323-329` (the chip), `:846-897` (`_HideButton` drops its word at `width <= Breakpoints.tinyPhone` and keeps it as a Tooltip)
- Modify: `lib/src/features/recording/i18n/recording_en.i18n.json` (`videoPanel.onTitle`, `videoPanel.onTitleNoScreen`)
- Test: `test/features/recording/rec_mode_chip_test.dart`, `test/features/game/compact_media_notes_test.dart` (one test)

**Interfaces:**
- Produces: `const RecModeChip({super.key, required bool isOn, required bool isScreenCapable, bool isLive = false})`
- Copy: `"onTitle": "Recording is on — screen, microphone and camera are captured this game"`, `"onTitleNoScreen": "Recording is on — microphone and camera are captured this game"`.

The channels, left to right, follow `panels.jsx` `RecMode`: `Icons.desktop_windows_outlined` (only when `isScreenCapable`), `Icons.mic_none_outlined` and `Icons.videocam_outlined`, 7 px apart. The screen glyph is the one plan 3's create form uses. `isScreenCapable` is this device's capability, exactly as the spec says ("two on a no-screen device"). Each of the three width thresholds grows by the glyph's 21 px when `isScreenCapable`. A recorded chip wears a Tooltip with `onTitle` or `onTitleNoScreen`.

The compact bar's first row is already full at 320 px (EG-568). The chip and its REC dot get the width the screen glyph needs from Hide's word, which goes on the narrowest phones (the icon and its colour still say Show or Hide, and the Tooltip carries the word). Task 11's spectator icon needs that room too. If a 320 px test still overflows, the chip's glyph gap drops from 7 to 4 below `_steadyLabelMinWidth`. Nothing else gives.

- [ ] **Step 1: Write the failing tests** (the existing three gain `isScreenCapable: true`)

```dart
testWidgets('a recorded game shows screen, microphone and camera, in that order')  // three icons; getCenter dx desktop < mic < videocam
testWidgets('a device that cannot share a screen shows microphone and camera only') // isScreenCapable false → desktop_windows_outlined findsNothing; Tooltip message onTitleNoScreen
testWidgets('a recorded game says what it captures')                                // Tooltip message onTitle
// compact_media_notes_test.dart
testWidgets('the narrowest phone fits three channels with Hide as an icon')         // pumpGamePage(width: 320, state: harnessGame(), room: await roomOutsideFakeClock(tester), overrides: [isScreenCaptureSupportedProvider.overrideWithValue(true)]) → takeException null; the Tooltip above gameHideVideo says videoPanel.hide; 'Hide' text findsNothing
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/recording/rec_mode_chip_test.dart test/features/game/compact_media_notes_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(recording): the REC chip must draw screen, microphone and camera in that order, the screen only where this device can share one, say what the game captures, and still fit the narrowest phone's bar (EG-639)`
- [ ] **Step 4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step 5: Run** `flutter test test/features/recording test/features/game`. Expect PASS. The 320 px compact tests (`compact_media_notes_test.dart`, `compact_controls_test.dart`, `game_page_layout_test.dart`) must report no exception. Then run the gate.
- [ ] **Step 6: Commit**: `feat(recording): the REC chip draws the screen beside the microphone and the camera, as the mockup's RecMode does, and two channels with its own tooltip on a device that cannot share a screen, while the narrowest phones' Hide gives up its word for the room (EG-639)`

### Task 5: Share again re-asks in its click and republishes what is missing

**Files:**
- Create: `lib/src/features/recording/domain/usecases/restore_capture_use_case.dart`
- Modify: `lib/src/features/recording/application/providers.dart` (`restoreCaptureUseCase`)
- Modify: `lib/src/features/recording/application/player_media.dart` (`captureGapsOf`)
- Modify: `lib/src/features/recording/application/recording_room.dart` (`restoreCapture`, `restorePlayerCapture`)
- Create: `test/features/recording/support/fake_local_participant.dart`
- Test: `test/features/recording/restore_capture_test.dart`

**Interfaces:**
- Consumes: plan 3's `CaptureDevicesRepository`, `CaptureSource`, `CaptureRefusal`, `captureDevicesRepositoryProvider`, `isScreenCaptureSupportedProvider`, `FakeCaptureDevices`.
- Produces:
  ```dart
  // domain/usecases/restore_capture_use_case.dart
  typedef CaptureRestore = ({LocalVideoTrack? screen, LocalVideoTrack? camera, LocalAudioTrack? microphone, CaptureRefusal? refusal});
  class RestoreCaptureUseCase {
    const RestoreCaptureUseCase({required this._repository});
    /// Opens each source in [missing] again: the screen first, before any await, and
    /// only the whole screen (a tab or a window is stopped and refused as
    /// isWrongSurface); then the camera, then the microphone. Keeps whatever it got
    /// even when another source is refused — each one back is one gap fewer.
    Future<CaptureRestore> call(Set<CaptureSource> missing);
  }
  // application/providers.dart
  @riverpod RestoreCaptureUseCase restoreCaptureUseCase(Ref ref);   // ref.watch(captureDevicesRepositoryProvider)
  // application/player_media.dart
  typedef CaptureGaps = ({Set<CaptureSource> unpublished, Set<CaptureSource> muted});
  /// What [participant] must publish live in a Full game and does not: camera and
  /// microphone, and the screen when [isScreenCapable]. A source the browser ended
  /// is unpublished (the SDK removes it); one muted is published but not live.
  CaptureGaps captureGapsOf(LocalParticipant participant, {required bool isScreenCapable});
  // application/recording_room.dart
  /// Re-asks, inside the click that calls it, for every required source this player
  /// is not publishing live, and publishes what comes back. Null when nothing is
  /// refused; null and nothing asked when the room is not joined.
  Future<CaptureRefusal?> RecordingRoom.restoreCapture();
  @visibleForTesting
  Future<CaptureRefusal?> restorePlayerCapture(LocalParticipant participant, RestoreCaptureUseCase restore, {required bool isScreenCapable});
  // test/features/recording/support/fake_local_participant.dart
  class FakeLocalPublication extends Fake implements LocalTrackPublication<LocalTrack> {
    FakeLocalPublication(this.source, {this.track, bool isMuted = false});   // sid 'pub-<source.name>'; muted; unmute({bool stopOnMute}) counts unmuteCount
  }
  class FakeLocalParticipant extends Fake implements LocalParticipant {     // overrides only what the code under test calls: getTrackPublicationBySource, publishVideoTrack, publishAudioTrack, removePublishedTrack, setTrackSubscriptionPermissions, setCameraEnabled, setMicrophoneEnabled
    FakeLocalParticipant({List<FakeLocalPublication> publications = const []});
    final List<String> calls;   // 'publishVideoTrack:<source>', 'publishAudioTrack', 'unmute:<source>', 'removePublishedTrack:<sid>', 'setTrackSubscriptionPermissions'
    List<ParticipantTrackPermission>? lastPermissions; bool? lastAllParticipantsAllowed;
    Object? failPublishOf;      // a TrackSource whose publish throws, persistently
  }
  ```

`CaptureSource` maps to `TrackSource` as camera → `camera`, screen → `screenShareVideo` and microphone → `microphone`. `captureGapsOf` reads `getTrackPublicationBySource`.

`RestoreCaptureUseCase.call` starts `_repository.captureScreen()` synchronously, holding the future, when `missing` contains the screen. Only then does it await anything. The camera and the microphone are asked for after the screen's answer, as plan 3's `RequestCaptureGrantUseCase` does. Unlike that use case, a refusal stops only the refused or wrong-surface track and keeps the others.

`restorePlayerCapture` works in this order:

1. It computes the gaps.
2. It calls `restore(gaps.unpublished)` **before its first await**, so the picker opens inside the click.
3. It unmutes each muted publication.
4. It awaits the restore, then publishes the tracks that came back: `publishVideoTrack` for screen and camera, `publishAudioTrack` for the microphone. Each publish sits in its own try. A failed publish stops that track and adds its source to the refusal.

It returns the merged refusal, or null. `restoreCapture()` reads the use case and `isScreenCaptureSupportedProvider` before its first await, then delegates to `restorePlayerCapture`.

- [ ] **Step 1: Write the failing tests** (`FakeCaptureDevices` + `FakeLocalParticipant`)

```dart
test('a lost screen is asked for again and published')                       // pubs camera+mic → asked == [screen]; calls contains 'publishVideoTrack:screenShareVideo'; result null
test('a lost screen and camera are asked for, the screen first')             // pubs mic → asked == [screen, camera]
test('a muted microphone is unmuted, not opened again')                       // mic muted → asked excludes microphone; unmuteCount 1
test('a tab or a window is refused in its own words and nothing published')  // tabOrWindow → refusal.isWrongSurface; screen track stopped; no publish
test('a screen that comes back is published even while the camera is refused')  // pubs mic; camera refused → screen published; refusal.missing == {camera}  (Review Focus 4)
test('a device that cannot share a screen is asked for camera and microphone only')  // isScreenCapable false, no pubs → asked == [camera, microphone]
test('nothing missing asks for nothing')                                       // all three published live → asked empty; null
test('a track that fails to publish is handed back and named')                // failPublishOf camera → camera track stopped; refusal.missing == {camera}
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/recording/restore_capture_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(recording): Share again must re-ask in its click for each required source the player is not publishing, the screen first and whole, unmute what is only muted, and publish whatever came back even when another source is refused (EG-639)`
- [ ] **Step 4: Implement**, then run build_runner.
- [ ] **Step 5: Run** `flutter test test/features/recording`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(recording): a player can restore a lapsed capture from the game — the room re-asks, inside the click, for each required source it is not publishing live, the whole screen first, unmutes what is only muted, and republishes what the browser hands back (EG-639)`

### Task 6: A screen switched to a tab or a window mid-game stops counting

**Files:**
- Modify: `lib/src/features/recording/domain/repositories/capture_devices_repository.dart` (new member), `lib/src/features/recording/data/repositories/capture_devices_repository_impl.dart`
- Modify: `lib/src/features/recording/application/recording_room.dart` (`dropScreenIfNotWhole`, a `Timer? _screenWatch`)
- Modify: `test/support/fake_capture.dart`
- Test: `test/features/recording/screen_surface_watch_test.dart`

**Interfaces:**
- Produces:
  ```dart
  // CaptureDevicesRepository
  /// Whether [track] still captures an entire screen. Chrome's "Share this tab
  /// instead" moves a live share to a tab without ending it.
  bool isStillWholeScreen(LocalVideoTrack track);       // impl: the datasource's isWholeScreen(track)
  // recording_room.dart
  /// Unpublishes this player's screen when it no longer shows the whole screen, so
  /// the server's poll sees it missing (spec: a switch to a tab or a window is a
  /// lapse). True when it dropped one.
  @visibleForTesting
  Future<bool> dropScreenIfNotWhole(LocalParticipant participant, CaptureDevicesRepository devices);
  // FakeCaptureDevices
  bool isStillWholeScreen(LocalVideoTrack track);       // false once switched
  void switchToTabOrWindow(LocalVideoTrack track);
  ```

`connect()` starts `_screenWatch = Timer.periodic(const Duration(seconds: 2), …)` after a player's media is published. It first cancels any previous one, and it captures the participant and the repository once. `ref.onDispose` cancels it. The member is named apart from the datasource's top-level `isWholeScreen`, so the impl can call that function without the class's own member shadowing it.

- [ ] **Step 1: Write the failing tests**

```dart
test('a screen switched to a tab or a window is unpublished')   // screen pub over fakeVideoTrack(.screenShareVideo); switchToTabOrWindow → true; calls contains 'removePublishedTrack:pub-screenShareVideo'
test('the whole screen stays published')                        // → false; no removal
test('with no screen published nothing is checked')             // camera + mic only → false
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/recording/screen_surface_watch_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(recording): a screen share switched mid-game to a tab or a window must be unpublished so the server sees it missing, and the whole screen must stay (EG-639)`
- [ ] **Step 4: Implement.**
- [ ] **Step 5: Run** `flutter test test/features/recording`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(recording): a screen share the player switches to a tab or a window mid-game is unpublished within two seconds, so the server counts it as the lapse the spec makes it rather than recording a tab (EG-639)`

### Task 7: The lapsing player is shown the countdown and Share again, and the opponent is told (GR-PRES-17)

Two review gates, each with its own RED and green commit. Part A is the recording side (what this client is missing, and the button that restores it). Part B is the game side (the two banners and the GR-PRES-17 test). Part B consumes Part A.

**Shared copy** (`game.connection.captureLapse`, added in Part B):

```json
"title": "Restore your screen sharing",
"countdown": "The game is lost in {time} unless your camera, microphone and screen are shared again.",
"countdownNoScreen": "The game is lost in {time} unless your camera and microphone are shared again.",
"notShared": "Your camera, microphone and screen must stay shared for the whole game. Share again now, or a 30-second countdown starts.",
"notSharedNoScreen": "Your camera and microphone must stay shared for the whole game. Share again now, or a 30-second countdown starts.",
"settling": "Time is up — settling the game…",
"opponentTitle": "Your opponent's recording stopped",
"opponentCountdown": "If it isn't back within {time}, you win by forfeit.",
"opponentSettling": "Their time is up — settling the game…"
```

#### Part A: what this client is not sharing, and the button that shares it again

**Files:**
- Create: `lib/src/features/recording/application/missing_capture.dart`
- Create: `lib/src/features/recording/presentation/widgets/restore_capture_button.dart`
- Modify: `lib/src/features/recording/integration/providers.dart` (export `MissingCapture`, `missingCaptureProvider`), `lib/src/features/recording/integration/widgets.dart` (export `RestoreCaptureButton`)
- Modify: `lib/src/features/recording/i18n/recording_en.i18n.json` (`capture.shareAgain`: "Share again"; add it beside the `capture` sentences plan 3's Task 6 Part A wrote, and create the group if that task named it differently)
- Modify: `lib/src/core/e2e_keys.dart` (`gameRestoreCapture`)
- Test: `test/features/recording/missing_capture_test.dart`, `test/features/recording/restore_capture_button_test.dart`

**Interfaces:**
- Consumes: `RecordingRoom.restoreCapture` and `captureGapsOf` (Task 5), and plan 3's `captureRefusalText` and `isScreenCaptureSupportedProvider`.
- Produces:
  ```dart
  // recording/application/missing_capture.dart
  /// What [participant] is not publishing live, or nothing while the room is not
  /// joined or its publish is still in flight. Pure, so it is tested without a room.
  @visibleForTesting
  Set<CaptureSource> missingCaptureOf(LocalParticipant? participant, {required bool isJoined, required bool isConnecting, required bool isScreenCapable});
  @riverpod
  class MissingCapture extends _$MissingCapture {          // → missingCaptureProvider
    /// The required sources this player is not publishing live: captureGapsOf's
    /// unpublished ∪ muted. Empty while the room is not connected or still
    /// connecting (its publish is in flight), and with no local participant.
    /// Listens to the room (a ChangeNotifier) and sets state only when the set
    /// changes; the listener is removed in ref.onDispose.
    @override Set<CaptureSource> build(String gameId);
  }
  // recording/presentation/widgets/restore_capture_button.dart
  class RestoreCaptureButton extends HookConsumerWidget {
    const RestoreCaptureButton({super.key, required this._gameId});  // key E2eKeys.gameRestoreCapture; busy from press to settle; refusal → AppSnack.of(context).error(captureRefusalText(context, refusal))
  }
  ```

`MissingCapture.build` watches `recordingRoomProvider(gameId)` and `isScreenCaptureSupportedProvider`, and passes `isJoined: roomState.room.connectionState == livekit.ConnectionState.connected` (imported `as livekit`, as `recording_room.dart` does, because Flutter has its own `ConnectionState`) and `isConnecting: roomState.isConnecting`, where `roomState` is the watched `RecordingRoomState`. A player's connect keeps `isConnecting` true until `publishPlayerMedia` returns, so the half-second between join and publish is not a gap.

The button's `onPressed` calls `ref.read(recordingRoomProvider(_gameId).notifier).restoreCapture()` directly, with no `await` before it, so the picker opens inside the click (Global Constraints). It sets `isBusy` before the call and clears it in `finally`, behind `context.mounted`.

- [ ] **Step A1: Write the failing tests.** The button test uses a `RecordingRoom` subclass over `roomOutsideFakeClock` whose `restoreCapture` is held on a `Completer` and counts its calls.

```dart
// missing_capture_test.dart (FakeLocalParticipant from Task 5)
test('a room still publishing misses nothing')                           // isConnecting true, no pubs → empty
test('a room not joined misses nothing')                                 // isJoined false → empty
test('a reloaded page that published camera and microphone misses the screen')  // pubs camera+mic, isScreenCapable true → {screen}  (Review Focus 2)
test('a muted microphone counts as missing')                             // mic muted → {microphone}
test('a device that cannot share a screen is not missing one')           // pubs camera+mic, isScreenCapable false → empty
// restore_capture_button_test.dart
testWidgets('a second press while the picker is open asks once')             // tap twice before completing → restoreCapture calls == 1  (Review Focus 3)
testWidgets('a refused source is said in its own words')                     // completes with CaptureRefusal(missing: {camera}) → captureRefusalText shown in a snack
testWidgets('a restore that worked says nothing')                            // completes null → no snack
```

- [ ] **Step A2: Run. Expect FAIL.** Run: `flutter test test/features/recording/missing_capture_test.dart test/features/recording/restore_capture_button_test.dart`
- [ ] **Step A3: Commit the RED test**: `test(recording): a player must be told what they are not sharing only once their room is joined and published, and Share again must ask once however often it is pressed and say a refusal in its own words (EG-639)`
- [ ] **Step A4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step A5: Run** `flutter test test/features/recording`. Expect PASS. Then run the gate.
- [ ] **Step A6: Commit**: `feat(recording): the client knows which required source it is not sharing live once its room is up, and a Share again button re-asks for them in its click, once per press, and names whatever is still refused (EG-639)`

#### Part B: the banners, on both sides of the board (GR-PRES-17)

**Files:**
- Create: `lib/src/features/game/presentation/widgets/capture_lapse_banner.dart` (`CaptureLapseBanner`, `OpponentCaptureBanner`)
- Modify: `lib/src/features/game/presentation/pages/game_page.dart:293-310` (`_InfoBarSection`: both banners after `OpponentOfflineBanner`; its class doc names them)
- Modify: `lib/src/features/game/i18n/game_en.i18n.json` (`connection.captureLapse`, the shared copy above)
- Modify: `docs/game-rules.md` (GR-PRES-17's two test columns)
- Test: `test/features/game/capture_lapse_banner_test.dart` (`@Tags(['game-rules'])` + `library;` header, as `connection_states_test.dart` has)

**Interfaces:**
- Consumes: `GamePresence.captureDeadline` (Task 2), `missingCaptureProvider` and `isScreenCaptureSupportedProvider` through `recording/integration/providers.dart`, and `RestoreCaptureButton` through `recording/integration/widgets.dart` (Part A).
- Produces:
  ```dart
  // game/presentation/widgets/capture_lapse_banner.dart
  class CaptureLapseBanner extends HookConsumerWidget { const CaptureLapseBanner({super.key, required this._gameId}); }
  class OpponentCaptureBanner extends HookConsumerWidget { const OpponentCaptureBanner({super.key, required this._gameId}); }
  ```

Both banners tick every 500 ms (`useState(DateTime.now())` + `Timer.periodic`, as `OpponentOfflineBanner` does). Times format with `formatCountdown` (`game/presentation/game_deadline.dart`, which rounds up, so 20.5 s reads `0:21`). A deadline more than 10 s gone is a leftover of a lapse already settled, never a countdown. The realtime sweep settles within a second, and the frame is not re-sent at a new round (Review Focus 1).

**`CaptureLapseBanner`** is drawn for a player (not a spectator) of a recordable game whose status `isLive`, while `gameConnectionProvider(gameId).isOnline`. Then:

- **A fresh own deadline** (`presence.captureDeadline(ownSide)`): the red banner with `title`, then `countdown` or `countdownNoScreen`, or `settling` once it has passed, then `RestoreCaptureButton`.
- **No deadline, but `missingCaptureProvider` non-empty:** the same banner with `notShared` or `notSharedNoScreen` and no countdown. This covers a reload and a rematch room (Review Focus 2), the re-ask plan 3 left here. Watch `missingCaptureProvider` only after the other conditions hold, so an Off game never creates a room.
- **Neither:** `SizedBox.shrink()`.

The no-screen variant follows `isScreenCaptureSupportedProvider`. The banner draws a red fill (`Palette.redFill16`) inside a `Palette.redBorder` border, with its own top padding as `OpponentOfflineBanner` has.

**`OpponentCaptureBanner`** is drawn for a player of a live game, while online and while the opponent is online (`presence.isOnline(ownSide.opposite)`; otherwise `OpponentOfflineBanner` speaks), with a fresh `captureDeadline(ownSide.opposite)`. It shows `opponentTitle` and `opponentCountdown`, or `opponentSettling`, and has no button. The server settles it, and there is no claim endpoint for a capture.

The GR-PRES-17 row's test columns become `test/features/game/capture_lapse_banner_test.dart` and `` `a lapsed capture counts down to the deadline the frame carries, for the player who must restore it and for the opponent` ``. The rule column stays verbatim.

- [ ] **Step B1: Write the failing tests.** The banner tests reuse `connection_states_test.dart`'s `_pump` shape, adding `missingCaptureProvider` (a stub notifier that counts its builds) and `recordingRoomProvider` (a `FakeRecordingRoom` subclass over `roomOutsideFakeClock` counting `restoreCapture`).

```dart
// capture_lapse_banner_test.dart
testWidgets('GR-PRES-17: a lapsed capture counts down to the deadline the frame carries, for the player who must restore it and for the opponent')
    // presence wcd = now + 20.5 s; white's view → title and countdown(time: '0:21') and Share again; then (UniqueKey) black's view → opponentTitle and opponentCountdown(time: '0:21'), no Share again
testWidgets('the lapsing player can share again from the banner')            // tap E2eKeys.gameRestoreCapture → restoreCapture calls == 1
testWidgets('a capture missing here shows the banner before the server counts')  // no deadline, missing {screen} → title and notShared shown; no countdown  (Review Focus 2)
testWidgets('a deadline from a lapse already settled is not a countdown')    // wcd = now − 11 s → no banner  (Review Focus 1)
testWidgets('a passed deadline says the game is being settled')              // wcd = now − 1 s → settling
testWidgets('a player whose own connection dropped sees the connection cover, not this') // connection offline → no capture banner
testWidgets('an offline opponent is the offline strip, not this')            // bo false + bcd set, own white → OpponentCaptureBanner shows nothing
testWidgets('a spectator is shown neither banner')
testWidgets('an unrecorded game shows nothing and opens no room')           // recordable false, stub would answer {screen} → nothing shown; the stub counts 0 builds
```

- [ ] **Step B2: Run. Expect FAIL.** Run: `flutter test test/features/game/capture_lapse_banner_test.dart test/game_rules_contract_test.dart`
- [ ] **Step B3: Commit the RED test together with the `docs/game-rules.md` columns**: `test(game): a lapsed capture must count down on both sides of the board to the deadline the frame carries, offer the lapsing player Share again, show a capture missing here before the server counts, and ignore a deadline already settled (GR-PRES-17) (EG-639)`
- [ ] **Step B4: Implement**, then run `dart run slang`.
- [ ] **Step B5: Run.** `flutter test test/features/game test/features/recording && flutter test --tags game-rules`. Expect PASS. The game-page suites now build `CaptureLapseBanner` over every recordable live game, so they must still pass unchanged. Then run the gate.
- [ ] **Step B6: Commit**: `feat(game): a player whose capture lapsed sees a red Restore your screen sharing banner counting down to the server's deadline, with a Share again that re-asks in its click — shown as soon as this client is not sharing, before the countdown — while the opponent is told their opponent's recording stopped and when they win if it stays off (GR-PRES-17) (EG-639)`

### Task 8: Opening a player's tile shows their screen large with the camera beside it

**Files:**
- Modify: `lib/src/features/recording/domain/entities/player_media.dart` (`isScreenOn`)
- Modify: `lib/src/features/recording/application/player_media.dart` (`playerMediaOf`, `screenTrackOf`)
- Modify: `lib/src/features/recording/presentation/widgets/player_media_overlay.dart` (layout, `screen`)
- Modify: `lib/src/features/recording/presentation/widgets/camera_tile.dart:9-124` (`onTap`)
- Modify: `lib/src/features/recording/presentation/widgets/recording_video_view.dart` (`ownNickname`; `_LiveVideo` passes each tile's `onTap`)
- Modify: `lib/src/features/game/presentation/blocks/video_block.dart:22-39` (`ownNickname`)
- Modify: `lib/src/features/recording/i18n/recording_en.i18n.json` (`overlay.title`: "{nickname}'s share", new `overlay.screenOn`: "Screen shared", `overlay.cameraLabel`: "Camera")
- Modify (record literals gain `isScreenOn: false`): `test/features/recording/mini_tile_state_test.dart`, `test/features/recording/opponent_camera_note_test.dart`, `test/features/recording/player_media_overlay_test.dart`
- Modify: `test/features/recording/video_hidden_panel_test.dart` (`_panel` passes `ownNickname: 'you'`)
- Test: `test/features/recording/player_media_overlay_test.dart`, `test/features/recording/camera_tile_open_test.dart`

**Interfaces:**
- Produces:
  ```dart
  typedef PlayerMedia = ({bool isCameraOn, bool isMicOn, bool isSpeaking, bool isScreenOn});
  /// The screen-share track to render for [participant], once subscribed and unmuted.
  VideoTrack? screenTrackOf(Participant? participant);
  PlayerMediaOverlayView({…, Widget? screen});        // beside the existing video (the camera)
  CameraTile({…, VoidCallback? onTap});
  RecordingVideoView({…, required String? ownNickname});  // null for a spectator
  ```

The layout follows `mobile.jsx` `MediaOverlay` (the spec's "picture-in-picture"). Under the header, a 16:10 area shows `screen` with `fit: .contain`. Under it, a foot row holds the camera in a 104×74 tile (`fit: .cover`, labelled `cameraLabel`) and then the device rows: camera, screen (only while `isScreenOn`, reading `screenOn`) and microphone.

Without a screen (a phone player, or one not sharing yet), the large area shows the camera as today and the foot keeps the device rows. `showPlayerMediaOverlay`'s doc drops "the product shares no screen, so the camera is the picture", and `_PlayerMediaOverlay` passes `screen: VideoTrackRenderer(screenTrackOf(participant)!)` when there is one. `screenTrackOf` reads the `TrackSource.screenShareVideo` publication the way `cameraTrackOf` reads the camera's, and `isScreenOn` is that publication present and not muted. On the wide tier, `_LiveVideo` gives each tile `onTap: () => showPlayerMediaOverlay(context, gameId:, nickname:, canMute: !isSpectator && nickname != ownNickname)`. `VideoBlock` passes `ownNickname` as the viewer's own side's nickname, or null for a spectator.

- [ ] **Step 1: Write the failing tests**

```dart
// player_media_overlay_test.dart
testWidgets('a shared screen is shown large with the camera beside it')   // screen: SizedBox.expand(key: Key('screen')), video: SizedBox.expand(key: Key('camera')) (an unsized SizedBox measures 0 in a loose box), isScreenOn true → getSize(screen).width > getSize(camera).width * 3; screenOn shown; title(nickname: 'qwerty56') == "qwerty56's share"
testWidgets('without a screen the camera is the picture')                  // screen null → Key('camera') sits in the large area (width > 300); screenOn findsNothing
// camera_tile_open_test.dart (RecordingVideoView over FakeRecordingRoom, as video_hidden_panel_test.dart pumps it)
testWidgets("tapping the opponent's tile on the wide panel opens their share with a mute") // tap the tile named qwerty56 → PlayerMediaOverlayView shown; E2eKeys.gameMuteOpponent shown
testWidgets('tapping your own tile opens it without a mute')               // ownNickname 'you' → no gameMuteOpponent
```

- [ ] **Step 2: Run. Expect FAIL.** Run: `flutter test test/features/recording/player_media_overlay_test.dart test/features/recording/camera_tile_open_test.dart`
- [ ] **Step 3: Commit the RED test**: `test(recording): opening a player's tile must show their shared screen large with their camera beside it, fall back to the camera alone without a screen, and open from the wide panel's tiles too (EG-639)`
- [ ] **Step 4: Implement**, then run `dart run slang`.
- [ ] **Step 5: Run** `flutter test test/features/recording test/features/game`. Expect PASS. Then run the gate.
- [ ] **Step 6: Commit**: `feat(recording): opening a player's tile shows their shared screen large with their camera beside it, as the mockup's media viewer does, from the compact tiles and now from the wide panel's tiles as well (EG-639)`

### Task 9: Settings and onboarding drop the two record-by-default toggles and offer Spectators can see me

Two review gates, each with its own RED and green commit. **Part A always ships.** It removes the two fields, which nothing reads and which the spec rules out, and the back's Task 13 removes them once this front is live. **Part B** is part of the spectator part, gated by Task 1.

#### Part A: the two record-by-default toggles are gone

**Files:**
- Modify: `lib/src/features/settings/data/models/user_settings_model.dart:44-68`, `lib/src/features/settings/domain/entities/user_settings.dart:31-53` (drop both fields and their comments)
- Modify: `lib/src/features/settings/presentation/widgets/sections/game_section.dart:64-81`, `lib/src/features/settings/i18n/settings_en.i18n.json` (drop `recordCamera`, `recordCameraDesc`, `recordScreen` and `recordScreenDesc`)
- Modify: `lib/src/features/onboarding/data/models/onboarding_models.dart:123-129`, `data/datasources/onboarding_remote_datasource.dart:59-71`, `domain/repositories/onboarding_repository.dart:15-19`, `data/repositories/onboarding_repository_impl.dart:31-41`, `domain/usecases/complete_onboarding_use_case.dart`, `application/onboarding_providers.dart:88-105`, `presentation/pages/onboarding_page.dart:33-34,54-60,88-93`, `presentation/steps/step_fair_play.dart` (whole)
- Modify: `lib/src/features/onboarding/i18n/onboarding_en.i18n.json` (`fairPlay`: rewrite `recordingTitle` and `recordingDesc`, drop `camera` and `screen`)
- Delete: `test/features/settings/recording_defaults_save_test.dart` (its layout test moves to `game_section_test.dart`)
- Modify: `test/features/settings/save_failed_toast_test.dart`, `test/features/settings/user_settings_mapper_test.dart` (drop the two "recording defaults" tests and the literals' fields), `test/features/onboarding/onboarding_steps_test.dart`, `test/features/onboarding/onboarding_page_test.dart` (its fake repository's `complete` override loses both parameters)
- Create (tests): `test/features/settings/game_section_test.dart`, `test/features/onboarding/onboarding_complete_request_test.dart`

**Interfaces:**
- Produces: `OnboardingCompleteRequest({String? selfAssessedLevel})`; `complete({String? selfAssessedLevel})` on the data source; `complete({StrengthLevel? level})` on the repository, the use case and `OnboardingController`; `const StepFairPlay({super.key})`.
- Copy (`onboarding.fairPlay`): `"recordingTitle": "Recording — Off or Full, the creator decides"`, `"recordingDesc": "Off records nothing. Full records both players' camera, microphone and screen for the whole game — you allow them before you sit down, and the recording is kept 30 days in case a result is disputed. Hiding the video on your screen never stops it."`

The back keeps both fields, defaulted to false, on `UserSettingsDto` and `OnboardingCompleteRequest` until its Task 13. So bodies without them are accepted, and the answer's extra keys are ignored on decode.

- [ ] **Step A1: Write the failing tests**

```dart
// user_settings_mapper_test.dart
test('a settings answer without the record-by-default fields still reads')  // UserSettingsModel.fromJson(json without them) does not throw (today `as bool` throws)
test('a settings save sends neither record-by-default field')               // userSettingsToUserSettingsModel(entity).toJson() has neither key
// game_section_test.dart (the _pump and _RecordingSettingsRepository of the deleted file)
testWidgets('Settings → Game offers no record-by-default toggles')          // 'Record camera by default' and 'Record screen by default' findNothing
testWidgets('flipping a toggle saves the whole settings')                  // tap the first SettingsToggle → saved.single.premove true, other fields unchanged
testWidgets('the game screen layout is chosen here too')                   // moved as is
// onboarding_complete_request_test.dart
test('completing onboarding sends no recording defaults')                   // const OnboardingCompleteRequest(selfAssessedLevel: 'club').toJson().keys == {'selfAssessedLevel'}
// onboarding_steps_test.dart (replaces 'StepFairPlay toggles report camera/screen changes')
testWidgets('the fair-play step explains Off and Full and arms nothing')    // recordingTitle shown; 'Camera — Off' and 'Screen — Off' findNothing
```

- [ ] **Step A2: Run. Expect FAIL.** Run: `flutter test test/features/settings test/features/onboarding`
- [ ] **Step A3: Commit the RED test** (with the deletion and the literal edits): `test(settings): settings and onboarding must neither read nor send the two record-by-default fields, and the fair-play step must explain Off and Full instead of arming a camera or a screen (EG-639)`
- [ ] **Step A4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step A5: Run** `flutter test test/features/settings test/features/onboarding`. Expect PASS. Run `grep -rnw --exclude='*.g.dart' --exclude='*.freezed.dart' --exclude='*.auto_mappr.dart' -e recordCameraDefault -e recordScreenDefault -e recordCamera -e recordScreen lib test`, which must print nothing (`-w` instead of `\b`, which macOS's BSD grep does not read the same way). Then run the gate.
- [ ] **Step A6: Commit**: `feat(settings): the two record-by-default toggles are gone from Settings → Game and the onboarding fair-play step, which explains Off and Full instead, since a Full game records camera, microphone and screen for its whole length and nothing ever read them (EG-639)`

#### Part B: Spectators can see me (spectator part — only after a Task 1 PASS)

**Files:**
- Modify: `lib/src/features/settings/data/models/user_settings_model.dart` (`@JsonKey(name: 'showToSpectators') @Default(false) bool isShownToSpectators`; the file's `ignore_for_file` gains `invalid_annotation_target`), `lib/src/features/settings/domain/entities/user_settings.dart` (`required bool isShownToSpectators`, same name, so auto_mappr maps it with no `Field`), and `game_section.dart` (a `SettingsRow` + `SettingsToggle` where the two toggles were)
- Modify: `lib/src/features/settings/i18n/settings_en.i18n.json` (`game.showToSpectators`, `game.showToSpectatorsDesc`)
- Create: `lib/src/features/settings/application/spectator_default_provider.dart`, `lib/src/features/settings/integration/providers.dart` (exports `isShownToSpectatorsByDefaultProvider`), `lib/src/features/settings/integration/settings_adapter.dart`
- Modify: `onboarding_providers.dart` (`complete`), `onboarding_page.dart` (`useState(false)` for the switch), `step_fair_play.dart` (an `OnbToggle` under the explainer), `onboarding_en.i18n.json` (`fairPlay.spectators`, `fairPlay.spectatorsHint`)
- Modify: the `UserSettings` literals in `save_failed_toast_test.dart`, `user_settings_mapper_test.dart` and `game_section_test.dart`
- Create (test): `test/features/settings/spectator_default_test.dart`. Test: `user_settings_mapper_test.dart`, `game_section_test.dart`, `onboarding_steps_test.dart`, `onboarding_page_test.dart`

**Interfaces:**
- Produces:
  ```dart
  /// The player's "Spectators can see me" default for a new game. False while
  /// settings load, on an error and when signed out: hidden until known.
  @riverpod bool isShownToSpectatorsByDefault(Ref ref);   // → isShownToSpectatorsByDefaultProvider, shaped like boardPreferences
  // settings/integration/settings_adapter.dart
  /// Stores the default through the settings autosave: awaits userSettingsProvider.future and
  /// saves a copyWith of it, because the PUT replaces the whole row.
  Future<void> saveShownToSpectators(Ref ref, {required bool isShown});
  // onboarding
  OnboardingController.complete({StrengthLevel? level, bool isShownToSpectators = false});  // after the complete succeeds, saveShownToSpectators only when true
  const StepFairPlay({super.key, required bool isShownToSpectators, required ValueChanged<bool> onSpectatorsChanged});
  ```
- Copy: settings `"showToSpectators": "Spectators can see me"` and `"showToSpectatorsDesc": "In recorded games, spectators watch your camera, microphone and screen live. Off: only your opponent and the recording see you. You can change it during a game."` Onboarding `"spectators": "Spectators can see me"` and `"spectatorsHint": "Off by default — only your opponent and the recording see you. Streamers turn it on."`

- [ ] **Step B1: Write the failing tests**

```dart
test('Spectators can see me travels both ways and is off when absent')     // fromJson {'showToSpectators': true, …} → entity isShownToSpectators true → toJson()['showToSpectators'] true; key absent → false
testWidgets('Spectators can see me is saved on its own')                    // tap SettingsToggle.at(4) → saved.single.isShownToSpectators true; premove unchanged
test('a guest and a player whose settings are loading are hidden from spectators')  // currentUser null → false; settings pending → false
test('a player who chose to be seen starts every game seen')               // settings isShownToSpectators true → true
testWidgets('the fair-play step reports the spectator switch')              // tap 'Spectators can see me — Off' → onSpectatorsChanged(true)
testWidgets('finishing onboarding with spectators allowed stores it')      // settingsRepositoryProvider fake → saved.single.isShownToSpectators true
testWidgets('finishing with the switch off writes no settings')            // saved empty
```

- [ ] **Step B2: Run. Expect FAIL.** Run: `flutter test test/features/settings test/features/onboarding`
- [ ] **Step B3: Commit the RED test**: `test(settings): Spectators can see me must be stored with the settings, off by default and while unknown, and set from Settings → Game and from the onboarding fair-play step (EG-639)`
- [ ] **Step B4: Implement**, then run `dart run slang` and build_runner.
- [ ] **Step B5: Run. Expect PASS.** Then run the gate.
- [ ] **Step B6: Commit**: `feat(settings): Spectators can see me is the player's default for every recorded game — off unless they turn it on in Settings → Game or at the onboarding fair-play step, and off while it is not yet known (EG-639)`

### Task 10: Spectators see a player only when the player lets them (spectator part — only after a Task 1 PASS)

Two review gates, each with its own RED and green commit. Part A keeps the per-game choice. Part B makes the room enforce it.

#### Part A: the choice, per game, on this device

**Files:**
- Create: `lib/src/features/recording/data/datasources/spectator_access_local_datasource.dart`, `lib/src/features/recording/domain/repositories/spectator_access_repository.dart`, `lib/src/features/recording/data/repositories/spectator_access_repository_impl.dart`, `lib/src/features/recording/domain/usecases/get_spectator_access_use_case.dart`, `lib/src/features/recording/domain/usecases/save_spectator_access_use_case.dart` (the `game_layout_*` shape)
- Create: `lib/src/features/recording/application/spectator_access.dart`
- Modify: `lib/src/features/recording/application/providers.dart` (the repository and the two use-case providers, each `ref.watch`ing what it wraps), `lib/src/features/recording/integration/providers.dart` (export `SpectatorAccess`, `spectatorAccessProvider`)
- Test: `test/features/recording/spectator_access_test.dart`

**Interfaces:**
- Consumes: `isShownToSpectatorsByDefaultProvider` (Task 9 Part B, through `settings/integration/providers.dart`).
- Produces:
  ```dart
  // data source: one key, 'recording.spectatorAccess' → '<gameId>:1' | '<gameId>:0' — the last game only (GR-PRES-18: one Full seat at a time)
  class SpectatorAccessLocalDataSource { const SpectatorAccessLocalDataSource(); Future<bool?> read(String gameId); Future<void> write(String gameId, {required bool isVisible}); }
  abstract interface class SpectatorAccessRepository { Future<bool?> read(String gameId); Future<void> write(String gameId, {required bool isVisible}); }
  // application/spectator_access.dart
  @riverpod
  class SpectatorAccess extends _$SpectatorAccess {   // → spectatorAccessProvider
    /// The choice stored for [gameId], else isShownToSpectatorsByDefault: false until either is known.
    @override bool build(String gameId);             // watches the default and returns it at once; the stored choice lands a tick later (GameLayoutController's shape)
    void set({required bool isVisible});             // applies at once, stored behind it
  }
  ```

The stored choice lands only while `ref.mounted`, and only if `set` has not run since this build: a flip made in the first tick must not be overwritten by the read it raced.

- [ ] **Step A1: Write the failing tests** (`SharedPreferences.setMockInitialValues({})` in `setUp`; `pumpEventQueue()` after a build)

```dart
// spectator_access_test.dart
test('a game starts from the settings default')                    // isShownToSpectatorsByDefaultProvider overridden true → true
test('until the default is known nobody but the opponent sees the player')  // default false → false
test('a choice made in the game survives a reload')                // set(isVisible: true); a new container over the same prefs → true
test('a choice made for another game does not carry over')         // set for g1; read g2 with default false → false
test('a flip made before the stored choice is read stands')        // prefs hold 'g1:0'; build, set(isVisible: true) before pumpEventQueue → true afterwards
```

- [ ] **Step A2: Run. Expect FAIL.** Run: `flutter test test/features/recording/spectator_access_test.dart`
- [ ] **Step A3: Commit the RED test**: `test(recording): whether spectators may see a player must start from their settings default, hidden while it is unknown, and a choice made in the game must outlive a reload for that game only (EG-639)`
- [ ] **Step A4: Implement**, then run build_runner.
- [ ] **Step A5: Run** `flutter test test/features/recording`. Expect PASS. Then run the gate.
- [ ] **Step A6: Commit**: `feat(recording): a player's choice of whether spectators may see them is kept per game on this device, starts from their settings default and is hidden until either is known (EG-639)`

#### Part B: the room enforces it with subscription permissions

**Files:**
- Modify: `lib/src/features/recording/application/recording_room.dart` (`publishPlayerMedia` gains the access step; `build` listens; `connect` records `_isPublisher`)
- Test: `test/features/recording/spectator_permissions_test.dart`

**Interfaces:**
- Consumes: `spectatorAccessProvider` (Part A), and plan 3's `publishPlayerMedia`.
- Produces:
  ```dart
  // recording_room.dart
  @visibleForTesting
  void applySpectatorAccess(LocalParticipant participant, {required bool isVisible, required Iterable<String> remoteIdentities});
  /// Whether [event] means the permissions must be sent again: someone joined, or the room came back.
  @visibleForTesting
  bool needsSpectatorAccessAgain(RoomEvent event);   // ParticipantConnectedEvent || RoomReconnectedEvent
  Future<RecordingRoomError?> publishPlayerMedia(LocalParticipant participant, CaptureGrant? held, {bool isVisibleToSpectators = false, Iterable<String> remoteIdentities = const []});
  ```

`applySpectatorAccess` does what Global Constraints says. Only the identities starting with `player-` are named, with `allTracksAllowed: true`. `publishPlayerMedia` calls it before its first publish. `connect` passes `ref.read(spectatorAccessProvider(gameId))` and `room.remoteParticipants.values.map((p) => p.identity)`. A choice that lands after the publish reaches the room through the listener below, so the first frame errs on hidden.

`build` listens to `spectatorAccessProvider(gameId)`. Its room listener calls `needsSpectatorAccessAgain`. Either way, a player's joined room (`_isPublisher`, a local participant, connected) gets `applySpectatorAccess` again. The class doc gains: "Who may subscribe to a player's tracks is set here, by the publisher; the recorder is exempt (EG-639 Task 1)."

- [ ] **Step B1: Write the failing tests**

```dart
// spectator_permissions_test.dart (FakeLocalParticipant from Task 5)
test('a player hidden from spectators lets only the opponent subscribe')    // isVisible false, ['player-2'] → allParticipantsAllowed false; permissions == [player-2, allTracksAllowed]
test('only players are named, never a spectator or the recorder')           // ['player-2', 'spectator-ab12cd', 'EG_x1'] → only player-2  (Review Focus 5)
test('a player who lets spectators see them allows everyone')               // isVisible true → allParticipantsAllowed true; permissions empty
test('the permissions are set before the first track is published')        // publishPlayerMedia(fake, grant) → calls.first == 'setTrackSubscriptionPermissions'
test('a player joining after us, or a reconnect, sets them again')          // needsSpectatorAccessAgain: ParticipantConnectedEvent and RoomReconnectedEvent true; TrackSubscribedEvent false  (Review Focus 5)
```

- [ ] **Step B2: Run. Expect FAIL.** Run: `flutter test test/features/recording/spectator_permissions_test.dart`
- [ ] **Step B3: Commit the RED test**: `test(recording): a player's room must let only the opponent subscribe unless the player chose otherwise, set that before anything is published and again whenever someone joins or the room comes back (EG-639)`
- [ ] **Step B4: Implement.**
- [ ] **Step B5: Run** `flutter test test/features/recording test/features/game`. Expect PASS. Then run the gate.
- [ ] **Step B6: Commit**: `feat(recording): spectators see a player's camera, microphone and screen only when that player lets them — the publisher limits subscriptions to the opponent before its first track goes out, from the settings default or the choice made for this game, and the recording is unaffected (EG-639)`

### Task 11: The switch sits next to Hide, and a spectator is told why a player is dark (spectator part — only after a Task 1 PASS)

Two review gates, each with its own RED and green commit. Part A is what a spectator sees of a private player. Part B is the player's switch on both tiers.

#### Part A: a spectator is told a player keeps their video private

**Files:**
- Modify: `lib/src/features/recording/domain/entities/player_media.dart` (`isPrivate`), `application/player_media.dart`, `presentation/widgets/mini_tile_state.dart` (`keptPrivate`), `mini_tile_view.dart` (its exhaustive switch gains the arm), `camera_tile.dart` (`isPrivate`, `_PrivateOverlay`), `recording_video_view.dart` (passes `isPrivate`, and gives a private tile no `onTap`), `recording_mini_tile.dart` (a private tile opens no overlay)
- Modify: `lib/src/features/recording/i18n/recording_en.i18n.json` (`videoPanel.keptPrivate`: "This player keeps their video private")
- Modify (record literals gain `isPrivate: false`): `test/features/recording/mini_tile_state_test.dart`, `test/features/recording/opponent_camera_note_test.dart`, `test/features/recording/player_media_overlay_test.dart`
- Test: `test/features/recording/mini_tile_state_test.dart`, `test/features/recording/mini_tile_view_test.dart`, `test/features/recording/camera_tile_private_test.dart`, `test/features/recording/player_media_private_test.dart`

**Interfaces:**
- Produces:
  ```dart
  typedef PlayerMedia = ({bool isCameraOn, bool isMicOn, bool isSpeaking, bool isScreenOn, bool isPrivate});
  // isPrivate: a RemoteParticipant whose camera publication has subscriptionAllowed == false
  enum MiniTileState { …, keptPrivate }        // decided right after hiddenByMe, before live: a private camera still reads as not muted
  CameraTile({…, bool isPrivate = false});
  ```

A `keptPrivate` mini tile draws `Icons.lock_outline` in `Palette.inkFaint` under a Tooltip of `keptPrivate`, and a tap does nothing. `CameraTile` draws `_PrivateOverlay` (the icon and `keptPrivate`) in place of `_HiddenOverlay`, and `_LiveVideo` gives it no `onTap` (Task 8's overlay would open on nothing).

- [ ] **Step A1: Write the failing tests**

```dart
test('a camera a spectator may not subscribe to reads as private')          // a RemoteParticipant fake (extends Fake) whose camera RemoteTrackPublication fake has subscriptionAllowed false → playerMediaOf(…).isPrivate
test('a player who keeps their video private reads so')                      // miniTileStateOf(media: isPrivate, isCameraOn) → keptPrivate
test("the viewer's own Hide still comes first")                              // isHidden + isPrivate → hiddenByMe
testWidgets('a private tile says why and opens nothing')                     // MiniTileView(state: keptPrivate, onTap: count++) → Tooltip keptPrivate; tap → count 0
testWidgets('a spectator is told the player keeps their video private')     // CameraTile(nickname: 'qwerty56', isConnecting: false, isPrivate: true) → keptPrivate text
```

- [ ] **Step A2: Run. Expect FAIL.** Run: `flutter test test/features/recording`
- [ ] **Step A3: Commit the RED test**: `test(recording): a spectator must be told a player keeps their video private instead of watching a spinner, on the compact tiles and the wide panel, and a private tile must open nothing (EG-639)`
- [ ] **Step A4: Implement**, then run `dart run slang`.
- [ ] **Step A5: Run** `flutter test test/features/recording test/features/game`. Expect PASS. Then run the gate.
- [ ] **Step A6: Commit**: `feat(recording): a spectator sees This player keeps their video private where a player who keeps it from spectators would be, and a private tile opens nothing (EG-639)`

#### Part B: the switch, next to Hide on both tiers

**Files:**
- Modify: `lib/src/features/recording/presentation/widgets/recording_video_view.dart` (`_VideoPanelLayout`: for a player, a row under `ShowHideSegment` with `videoPanel.spectatorsCanSee` and a `MiniSwitch` keyed `E2eKeys.gameSpectatorAccess`)
- Modify: `lib/src/features/game/presentation/blocks/info_bar_block.dart` (`_CompactBar` reads `spectatorAccessProvider` through `recording/integration/providers.dart` for a player; `_CompactRows` row 1 adds `_SpectatorsButton` after `_HideButton`, in the room Task 4 freed)
- Modify: `lib/src/features/recording/i18n/recording_en.i18n.json` (`videoPanel.spectatorsCanSee`: "Spectators can see me", `videoPanel.spectatorsOnHint`: "Spectators see your camera, microphone and screen", `videoPanel.spectatorsOffHint`: "Only your opponent and the recording see you")
- Modify: `lib/src/core/e2e_keys.dart` (`gameSpectatorAccess`, one key for both tiers, since the wide panel and the compact bar are never mounted together)
- Test: `test/features/recording/spectator_switch_panel_test.dart`, `test/features/game/compact_spectator_access_test.dart`

**Interfaces:**
- Consumes: `spectatorAccessProvider` (Task 10 Part A).

`_SpectatorsButton` is 22×22 and icon-only, like `_FlipButton`. It shows `Icons.groups_outlined` in `Palette.yellow` (the gold `_HideButton` uses for its on state; there is no `Palette.gold`) when on and `Icons.group_off_outlined` in `Palette.inkDim` when off, with a Tooltip of `spectatorsOnHint` or `spectatorsOffHint`. It is drawn for a player of a recordable game that is not waiting, and never for a spectator. Its `onTap` is `() => ref.read(spectatorAccessProvider(gameId).notifier).set(isVisible: !isVisible)` (never a tear-off).

- [ ] **Step B1: Write the failing tests** (`SharedPreferences.setMockInitialValues({})` in `setUp`)

```dart
testWidgets('the video panel offers a player the spectator switch')          // RecordingVideoView(isSpectator: false) → spectatorsCanSee; tap gameSpectatorAccess → spectatorAccessProvider true
testWidgets('a spectator gets no spectator switch')                          // isSpectator true → findsNothing
testWidgets('a player lets spectators see them from the compact bar')        // pumpGamePage(width: 390, state: harnessGame(), room: await roomOutsideFakeClock(tester)) → tap gameSpectatorAccess → provider true
testWidgets('an unrecorded game has no spectator switch')                    // isRecordable false → findsNothing
testWidgets('the narrowest phone fits the spectator switch beside Hide')     // width 320, recordable, live, room as above, isScreenCaptureSupportedProvider overridden true → takeException null
```

- [ ] **Step B2: Run. Expect FAIL.** Run: `flutter test test/features/recording/spectator_switch_panel_test.dart test/features/game/compact_spectator_access_test.dart`
- [ ] **Step B3: Commit the RED test**: `test(recording): a player must find Spectators can see me next to Hide on every tier, a spectator and an unrecorded game must get no switch, and the narrowest phone must still fit it (EG-639)`
- [ ] **Step B4: Implement**, then run `dart run slang`.
- [ ] **Step B5: Run** `flutter test test/features/recording test/features/game`. Every 320 px test must report no exception. Then run the whole suite: `flutter test && (cd packages/pc2e_responsive && flutter test)`. Then run the gate.
- [ ] **Step B6: Commit**: `feat(recording): Spectators can see me sits next to Hide — a switch on the wide video panel and an icon in the compact bar — and takes effect for the room at once (EG-639)`

### Task 12: Prove it in a real browser (owner)

No code unless a check fails. A failure becomes a `fix(…)` with its own RED test before it. Only a person can click through the screen picker.

- [ ] **Step 1:** Run the web client against plan 2's back with `dart run tool/gen_config.dart dev && flutter run -d chrome`, then `git checkout -- lib/app_config.dart`. Set up account A in Chrome, account B in a second profile, and C signed out in an incognito window. A creates a Full game and B joins it.
- [ ] **Step 2: Chip and viewer.** Both see three glyphs on the chip. B taps A's tile and sees A's screen large with A's camera beside it.
- [ ] **Step 3: Lapse.** A presses Chrome's Stop sharing. Within about 5 s A sees "Restore your screen sharing" counting down from 0:30, and B sees "Your opponent's recording stopped". A presses Share again and picks Entire screen. Both banners clear within about 5 s.
- [ ] **Step 4: The SDK's behaviour, which the spec says to verify, not assume.** Revoke the camera in site settings, then unplug a USB camera, and use "Share this tab instead" if Chrome offers it. Each must bring up the banner. Note in EG-639 whether the source was unpublished, muted, or neither.
- [ ] **Step 5: Forfeit.** A lets the lapse run out. A's card reads "Forfeit — recording stopped" and B's reads "You win — their recording stopped". Before the second move, the round is voided and names A.
- [ ] **Step 6: Reload and rematch.** A reloads mid-game. The banner shows with no countdown, and Share again works in its click. Rematch after the room was deleted; the same banner appears.
- [ ] **Step 7: Spectators.** C opens the game and sees "This player keeps their video private" on both tiles. A turns Spectators can see me on, and C sees A within a second. A reloads, and the switch is still on. B always sees A.
- [ ] **Step 8: Recording.** The round's MP4 in `pc2e-recordings` shows both cameras and both screens, including the stretch where A was private. Note in EG-639 whether a 1080p grid keeps a screen readable (spec *Known limitations*).
- [ ] **Step 9: Phone browser.** The chip shows two glyphs, and Share again asks for the camera and the microphone only.
- [ ] **Step 10: E2E.** Run `bash tool/e2e_web.sh -t patrol_test/web/first_game_test.dart`. Its game is Off, so it is the regression check that an Off game shows no chip channel, banner or switch.


### Known limitations (not tasks)

- The client judges its own gaps by this device's capability (`isScreenCaptureSupportedProvider`), not by what the seat declared: no endpoint returns a seat's required sources. A player seated from a desktop who continues on a phone sees no early banner and, once the server's `wcd`/`bcd` arrives, the no-screen wording and a Share again that cannot share a screen. The reverse (seated on a phone, continued on a desktop) shows an early banner the server never backs with a countdown. Both are rare. The fix is the server sending the seat's required set (a follow-up for plan 2's back), not a client guess.
- A rematch round that opens a new room loses the screen with the old room, so the player presses Share again once per round inside the server's 30 s start window (Review Focus 2). Keeping the screen across rounds needs the held track to outlive the room, which the SDK stops on unpublish.

---

**Deploy:** in one front deploy together with plan 3, after plan 2's back is live (its Tasks 1–12), and before the back's Task 13 and `LOBBY_RECORDING_ENFORCE_UNDECLARED=true`. If Task 1 failed, hold the deploy per its fallback. Put commit links in EG-639.
