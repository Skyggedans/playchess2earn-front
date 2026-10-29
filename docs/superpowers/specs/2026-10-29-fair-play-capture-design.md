# Fair-play capture — design

2026-10-29, EG-639. The product owner (moykin) decided the behaviour below in
conversation, against his own mockup bundle of 2026-06-22
(`home-form.jsx`, `home-lobby.jsx`, `game-improved/panels.jsx`,
`game-improved/mobile.jsx`). Where this document says **writer's call**, the
decision was made while writing it and is open to correction.

## Intent

A game's creator decides whether the game is played on the record. **Off**: nothing
is captured. **Full**: both players hand over camera, microphone and screen
*before* they are seated, the capture runs for the whole game, and it is kept so
that a moderator can re-check the game if somebody complains. A player who does
not want to look at their opponent can hide the feed on their own screen; that
never stops their own capture. The point is evidence for cheat disputes, not a
video call.

Today the client does something else: the create form drops **Off** as soon as a
stake is set and shows an inert **Required** card with two glyphs (camera, mic),
there is no screen capture anywhere in the client, and nobody who joins a
recorded game is asked for anything before being seated.

## What exists today

Front (this repo):

- `create_game/presentation/sections/fair_play_section.dart` — Off/Full while
  free, a non-tappable **Required** once staked; deliberately no screen glyph.
- `recording/application/recording_room.dart` — joins the LiveKit room and, for
  players, publishes camera + microphone. **Hide** (`videoHiddenProvider`) only
  disables this viewer's *subscriptions* (`publication.enable()/disable()`,
  line 285); the viewer's own publishing and the server recording continue.
  This already matches the owner's Hide rule.
- `recording/application/media_readiness.dart` — the creator's waiting-room
  probe for camera + microphone. It *releases* the tracks before the game starts
  and re-opens them when the room publishes. Only the viewer's own seat shows
  readiness (`info_bar_block.dart` `_SeatStatusTag`); a joiner is never probed.
- `lobby/presentation/widgets/lobby_board.dart` `join()` — calls
  `PUT /lobby/{id}/accept` straight away.
- Rec chip in the lobby row and `RecModeChip` in the game info bar already exist.
- Disconnect forfeit: `GameConclusionReason.disconnect`, the result popup's
  abandonment copy, and `POST /game/{id}/claim-forfeit`.

Back (`playchess2earn-back`, paths under `src/main/kotlin/com/playchess2earn/`):

- The staked-must-record rule: `chess/lobby/RecordingPolicy.kt:47-60`
  (`requireRecordingFor`, 400 "Games played for a stake must be recorded"),
  called from `LobbyService.kt:245` (lobby create, challenges included) and
  `MatchmakingService.kt:103`. Config `LOBBY_RECORDING_ENFORCE` /
  `LOBBY_RECORDING_MIN_STAKE` (`application.yml:720-722`). Tests:
  `RecordingPolicyTest.kt` (7), `AntiCheatKillSwitchTest.kt:249-259`. No GR id.
- Recording: one LiveKit room per game (all rematch rounds), Room Composite
  egress, `layout=grid`, MP4 per round to S3 bucket `pc2e-recordings`
  (`LiveKitService.kt:224-244`). It composites every publisher, so a published
  screen-share track is recorded with no back change. Rooms exist only for
  `recordable` games; the token endpoint returns 403 otherwise
  (`LiveKitService.kt:49-51`).
- Token: players get `CanPublish`, no `CanPublishSources` restriction;
  everyone else (anonymous included) is a hidden subscriber
  (`LiveKitService.kt:44-102`) — **spectators can watch the players' feeds
  live**.
- Webhooks `POST /webhooks/livekit` (`LiveKitWebhookController.kt`): camera
  `track_published` / `track_unpublished` / `track_muted` feed
  `CameraPresenceService` (table `camera_presence`), which nothing reads.
  Microphone and screen are ignored; `track_unmuted` is not handled.
- Disconnect forfeit: a 60 s grace window on STOMP presence
  (`GamePresenceService.kt:51-67`, `GameService.checkDisconnectDeadline`
  `:477-562`) → `FORFEIT`/`DISCONNECT`, pot to the opponent; fewer than 2 moves
  voids and refunds (GR-PRES-11).
- `PUT /lobby/{id}/accept` (`LobbyService.kt:308-358`) checks nothing about
  media.

### Privacy gaps found on the way — prerequisites, not side notes

The create form promises "Encrypted, kept 3 days, reviewed by a moderator only
if reported". None of that is true today (the decisions that fix it are under
*Privacy prerequisites*):

- `GET /game/{id}/recording` and `/rounds/{n}/recording` are `permitAll`
  (`WebSecurityConfig.kt:117-118`): **anyone, anonymous included, who knows a
  game id gets a one-hour presigned MP4 URL.**
- There is no retention: no S3 lifecycle rule, no deletion job.
- No moderator or report flow reads recordings at all.
- Encryption at rest is unverified.

Adding the screen makes this materially worse — a screen shows other tabs,
notifications, messages. **Screen capture must not ship before recordings are
closed and expire.**

## Decisions (the owner's)

1. The creator chooses **Off** or **Full** at **any** stake. The back rule
   "a staked game must be recordable" is switched **off, not deleted**: the
   owner wants to see whether players ask for it back. The back already has the
   switch — `LOBBY_RECORDING_ENFORCE=false` (and `LOBBY_RECORDING_MIN_STAKE` for
   a threshold later) — so `RecordingPolicy` and its tests stay. The front
   still offers Off at every stake; if the rule is turned back on, the form has
   to learn the threshold from the server instead of hard-coding it. (It was
   Andrii's deliberate August decision; he is to hear it from the owner.)
2. **Full** = camera + microphone + screen for both players, granted *before*
   seating.
3. A joiner who refuses any required source is not seated. The server never
   hears of the attempt; the game stays in the lobby for the next player.
4. Where the browser/device cannot capture a screen at all (phones; mobile
   browsers have no `getDisplayMedia`), Full means camera + microphone.
5. In a Full game nobody can switch capture off from the app. **Hide** removes
   the opponent's feed from the viewer's own screen only; the viewer is still
   shown as sharing, and recording continues.
6. When the capture really stops mid-game (the browser's own "Stop sharing"
   bar, a revoked permission, an unplugged camera): the player gets a
   30-second banner to restore it, clocks keep running, the opponent is told,
   and when it runs out the game is lost as if abandoned — the stake goes to
   the opponent.
7. **Off**: nothing is recorded.
8. Each player decides for themselves whether **spectators** may see them
   live — streamers want to be watched; most players do not want their screen
   shown to strangers. The opponent and the recording are not affected by it.

## Goals

- The create form matches the mockup: two options, **Off** ("No recording")
  and **Full** (camera · screen · mic glyphs, REC badge), selectable at every
  stake; the note under it shown for Full.
- Full is enforced on every path that seats a player: lobby Join, challenge
  accept, "Find an opponent" matchmaking, and the creator's own create.
- Screen share is captured, published and recorded on every browser that
  supports it.
- A lapse is detected **by the server** and settled by the server.
- What the UI promises about storage and access is true.

## Non-goals (this ticket)

- Screen capture in the native Android/iOS apps (Android MediaProjection; iOS
  Broadcast Upload Extension). Separate ticket; until then the apps follow
  decision 4.
- Tournament recording modes (Off / Optional / Full in the wizard) and the
  stubbed consent in `TournamentEntrantResolver.kt:46-48`.
- A moderator UI to watch recordings. This ticket only restricts access to
  the case panel; how the panel watches is the tribunal's ticket.
- Live camera/mic in **Off** games (see *Off games* below).

## Anti-goals

- Turning a device on without the player having agreed to it on that game.
- A "can't turn it off" claim the browser does not honour. The browser always
  offers its own "Stop sharing"; the design handles the lapse instead of
  pretending.
- Recordings reachable by anyone other than the panel of a case about that
  game, and administrators.
- Trusting the client to report its own lapse — a cheater simply would not.

## Behaviour

### Create form

- Off and Full always shown, at any stake; Full is the default when a stake is
  set, Off when free (writer's call — matches today's free default and nudges
  staked games to the record).
- Full shows three glyphs: camera, screen, mic. On a device that cannot capture
  a screen it shows two and says why in the info tooltip (writer's call).
- On **Start the battle** with Full, the browser is asked for camera, mic and
  (where capable) screen *in that click* — `getDisplayMedia` needs the user
  gesture. Any refusal: the game is not created, the form stays filled, and an
  inline message says which source is missing and how to allow it in the
  browser's site settings.
- **Find an opponent** with Full: the same grant in the same click before the
  search starts. Matchmaking pairs Full only with Full and Off only with Off
  (writer's call; today pairing carries the flag from the search).

### Lobby

- The row's Video column keeps "● Rec" / "— off".
- **Join** on a Rec row asks for the sources in the Join click, before
  `PUT /lobby/{id}/accept`. Refused → an inline/snack message ("This game
  requires camera, screen and microphone" + how to allow), no accept call, the
  row stays. Same for accepting a challenge from the bell or the profile panel.

### Holding the grant until the game starts

The screen grant cannot be re-asked without a fresh click, so the tracks
obtained at the click are **held** (app-scoped, not page-scoped) and published
when the room connects — unlike today's readiness probe, which releases them.

- Joiner: held for the seconds between Join and the room connecting.
- Creator: held while the game waits in the lobby, which can be an hour; the
  browser shows its "sharing your screen" bar the whole time. If the creator
  stops it while waiting, their lobby game is withdrawn (cancelled, stake
  refunded) and they are told why (writer's call — the alternative is a
  re-grant handshake at match time that the mockup does not have).
- A reload loses the held tracks. A creator who reloads while waiting is shown
  a "Share again to stay in the lobby" action in the waiting room (writer's
  call); a game that starts before they re-share runs into the lapse rule.

### In the game

- `RecModeChip` shows the three channels (screen, mic, camera) as in
  `panels.jsx` `RecMode`; two on a no-screen device.
- Hide stays as it is (subscriptions only). The video strip's hidden note keeps
  saying recording continues.
- Opening a player's tile shows their screen large with the camera as a
  picture-in-picture (`mobile.jsx` media viewer). The opponent always sees it;
  spectators only as the next section allows.
- Waiting room readiness shows camera & mic and "Screen capture allowed", as in
  `panels.jsx` `WaitingRoom`.

### Spectators

- One switch per player, **"Spectators can see me"**, covering that player's
  camera, microphone and screen together (writer's call — one switch a
  streamer flips once, rather than three that a casual player has to reason
  about).
- **Off by default** (the owner's, confirmed — privacy by default). This changes
  today's behaviour, where every spectator, anonymous included, sees and hears
  both players' cameras.
- The default lives in Settings → Game, replacing the two toggles "Record
  camera by default" / "Record screen by default". Those are stored on the
  server but nothing reads them, and they describe a per-game opt-out that
  decision 5 rules out (writer's call to remove them).
- During the game the player can flip it from the video strip, next to Hide;
  it takes effect at once. The spectator sees the feed, or a placeholder
  "This player keeps their video private".
- It never affects the opponent's view or the recording.
- Enforced by the SFU, not by hiding tiles in the spectator's UI: the
  publisher's track subscription permissions (allow the opponent and the
  egress recorder; allow everyone when the switch is on) or an equivalent
  server-side grant. Whichever is used must be proven not to stop Room
  Composite egress from recording the tracks.

### What counts as a screen

The **whole screen**, not a tab or a window (writer's call, from the intent: a
shared chess tab shows nothing the move data does not). The request prefers a
monitor (`displaySurface: 'monitor'`, the own tab excluded); after the grant the
track's `getSettings().displaySurface` must be `monitor`, otherwise the grant
is refused with its own message ("Share your entire screen, not a tab or a
window"). Switching the shared surface mid-game to anything but a monitor
(Chrome's "Share this tab instead") is a lapse. With several monitors one is
shared — a known limitation, not a rule. `screenCapable` = the browser has
`getDisplayMedia` and reports `displaySurface`.

### One Full table at a time

A player holds at most one Full seat — waiting in the lobby, in a pending
challenge, searching, or playing (writer's call). One grant then belongs to one
room, and one "Stop sharing" cannot lapse several games. The server refuses a
second Full create/accept/search with its own error and message; Off tables are
not limited. A new game rule, so it gets a GR id.

### Consent

The player's explicit choice in that game — picking Full, or pressing Join on a
Rec row — plus the browser grant is the consent. The server stores, per seat,
the required sources and when they were declared; that row is the consent
record a dispute can point to (writer's call). The onboarding fair-play step
(`onboarding/presentation/steps/step_fair_play.dart`) loses the same two
"Record … by default" toggles as Settings and shows the spectator switch and a
short explanation of Off/Full instead; the two fields leave the settings schema
in both repos.

### A lapse

- Per seat, the server knows the required sources: the client declares
  `screenCapable` with the create/accept/search call and the server stores the
  required set (camera, mic, + screen if capable).
- **Detection is server-side polling, not webhooks alone.** LiveKit sends no
  `track_muted`/`track_unmuted` webhooks (the back's existing `track_muted`
  branch never fires), and the LiveKit clients *mute* rather than unpublish a
  camera or mic whose device is unplugged or whose permission is revoked. So
  for every live Full game the server polls the room's participants
  (RoomService `ListParticipants`, a few seconds apart) for each required
  source being published **and unmuted**; `track_published` /
  `track_unpublished` webhooks are only a fast path. The Flutter SDK's
  behaviour on a revoked/unplugged device and on the browser's "Stop sharing"
  is to be verified, not assumed.
- From game start each player has 30 s to have every required source live.
  After that, a required source missing or muted starts a 30 s lapse; its
  return clears it.
- The lapse is pushed on the existing `/topic/game/{id}` (no new destination,
  so no STOMP allow-list change): the lapsing player sees a red banner
  "Restore your screen sharing" with the countdown and a button that re-asks in
  that click; the opponent sees "Your opponent's recording stopped" with the
  countdown.
- Expiry, swept like the disconnect deadline: `FORFEIT` with a new
  `GameConclusionReason` (e.g. `CAPTURE_LOST`), pot to the opponent; fewer than
  2 moves voids and refunds, mirroring GR-PRES-11 (writer's call). The result
  popup gets its own copy.
- **Nobody is blamed for the platform** (writer's call, after GR-PRES-07):
  - The room or the egress never came up (LiveKit down, token endpoint
    failing — both fail softly on purpose, GR-FRAME-13/14): no lapse clock
    arms; the game plays on unrecorded and is flagged for moderators.
  - Both players lapse at once: presumed a platform fault — void, both stakes
    refunded.
  - One player's media path fails while their STOMP stays up (UDP/TURN
    blocked): indistinguishable from a deliberate stop, so the lapse stands —
    as a dropped connection forfeits today.
  - A lapse and a disconnect at once: the disconnect window governs.
- Andrii documented the opposite stance in the back
  (`chess/livekit/CameraPresence.kt`: a dropped connection and a covered
  camera look identical, "so this feeds a report and a moderator, never an
  automatic forfeit"). The owner weighed that stance — under it the game
  simply plays on to mate or the flag, unrecorded, and the honest player can
  only complain afterwards — and kept the forfeit: a capture that stays down
  past the 30 s banner loses the game. Andrii should hear it from the owner
  alongside decision 1.
- **Undeclared seats** — a client that sends no `screenCapable`: during the
  rollout nothing is enforced for them. Once the front is deployed a cutover
  flag on the back treats an undeclared seat in a Full game as camera + mic
  required (writer's call), so leaving the field out is no way around the rule.
- These are game rules: the back allocates `GR-<AREA>-<nn>` ids first, both
  `docs/game-rules.md` copies get the rows, and one tagged test per repo.

### Off games

Nothing is recorded and there is no room (today's behaviour). The owner said
players can additionally switch camera, mic and screen on and off during a
game; the writer reads that as **live-only, unrecorded sharing in Off games**
(the mockup's "Recording is off this game — nothing is being saved; your
opponent still sees and hears you live"). It needs rooms for unrecorded games
without egress, so it is a follow-up ticket, not this one — to be confirmed
with the owner.

## Privacy prerequisites (back, ship first)

- **Who may open a recording** (the owner's decision): only the moderators
  seated on a tribunal case about that game — the voting panel, and the appeal
  panel for an appeal — and only while that case or its appeal is open; plus
  administrators. Not "any MODERATOR": the role is self-serve (reputation,
  calibration test, bond — `chess/tribunal/TribunalModeratorService.kt`), and a
  screen shows other tabs and messages. The read endpoints stop being
  `permitAll`; they need the game → round → case → panel lookup and the
  precedent of the case dossier (`TribunalController.kt:58`,
  `TribunalQueryService.kt`), except that a resolved case does **not** open the
  video to every moderator. Nothing in this front reads the endpoints today, so
  nothing breaks here.
- **Retention** (the owner's decision): 30 days after the game ends — the
  auto-detection window (`FairPlayProperties.sweepWindow`) — and longer only
  while a case about that game, reported or auto-detected, is open, through the
  end of its appeal window. This is a database-driven sweep job, not a plain S3
  lifecycle rule, because the hold depends on case state. The form's note
  changes from "kept 3 days" to "kept 30 days".
- Encryption at rest: verify bucket SSE; if it cannot be guaranteed, the form's
  note drops the word "Encrypted".

## Deploy order

Back first, in this order: privacy prerequisites → the `screenCapable`
declaration, required-source tracking, one-Full-table and the lapse rule
(inert for undeclared seats) → removing the staked-must-record rule. Then the
front. Then the back's cutover flag for undeclared seats. The old client never
declares, so it is never forfeited for a source it cannot publish.

## Known limitations

- `screenCapable` is the client's claim. A modified desktop client can claim it
  cannot share a screen. The stored required set and the published sources are
  visible to moderators in review; a fair-play weight for "staked, Full, no
  screen on a desktop user agent" is a possible follow-up.
- Grid composite egress puts two cameras and up to two screens in one frame;
  whether a 1080p grid keeps a screen readable enough for review is to be
  checked on the first real recording, and may call for a different layout or
  per-track egress.

## Left to the builder

- How the held tracks are owned and handed to the room (provider shape,
  lifetime, error mapping), within the house architecture.
- Capability detection (`getDisplayMedia` presence), the exact copy, the
  banner's placement on phone and desktop.
- Track-level subscription permissions vs a server grant for the spectator
  switch, as long as egress still records the tracks.
- Whether the spectator switch is stored per user on the server (with the
  settings) or only in the client; it must survive a reload mid-game.
- Retention mechanism and the moderator role check on the back.
