# Challenges — design

2026-07-06. Direct player-to-player money-game challenges: the "Upcoming
challenges" panel on the own-profile Overview tab (per `design/Profile.html`),
a wired Challenge button in the Players table (hidden on the viewer's own
row), and the backend gaps that make the existing challenge flow actually
usable.

## Existing foundation (reused, not rebuilt)

The backend already models a challenge as a `LobbyGame` with
`type = CHALLENGE` + `nicknameToChallenge`: creation reserves the stake,
notifies the challenged user (`INVITE_TO_GAME` notification over
`/topic/user/{id}/notifications`), `PUT /lobby/{id}/accept` reserves the
accepter's stake, seats them and starts the game
(`LobbyGameReadyToStartEvent` → `GameService.createGame`), and
`DELETE /lobby/{id}` (allowed for creator *and* challenged) cancels with a
refund. The Flutter app already has: the gold `ChallengesCard` UI
(`overview_rail.dart`, demo data), `INVITE_TO_GAME`/`GAME_ACCEPTED`
notification tiles with Accept/Decline, `nicknameToChallenge` in the
create-game DTO and `Game` entity, and the lobby accept/cancel use cases.

## Backend changes (playchess2earn-back)

1. **Incoming list**: `GET /lobby/challenges/incoming` → `List<LobbyGameDto>`
   of WAIT challenges addressed to the caller
   (`findByNicknameToChallengeAndTypeAndStatusOrderByCreatedAtDesc`).
2. **Fix bell-accept** (`NotificationService.accept`, `INVITE_TO_GAME`): the
   current path publishes `NotificationInviteAcceptedEvent` without reserving
   the accepter's stake or seating them, and sends `GAME_ACCEPTED` with the
   wrong actor; `GameService.createGame` then dies on the missing second
   player. Fix: delegate to `LobbyService.acceptGame(user, game.id)` (mirrors
   how friendship-accept delegates to `FriendService`). Remove the now-dead
   `NotificationInviteAcceptedEvent` + its `GameService` listener.
3. **Privacy**: challenge games must not leak into the public lobby —
   exclude `type = CHALLENGE` from `LobbyRepository.filter` /
   `findPosition` / `findFilterPosition`, and skip the `/topic/lobby`
   broadcasts (+ filter topics, + `LobbyGameCreatedEvent`) for challenge
   games in create/accept/cancel.
4. **Authorization**: `acceptGame` requires
   `user.nickname == lobby.nicknameToChallenge` for challenge games.
5. **Decline feedback + bell cleanup**: publish
   `LobbyGameCanceledEvent(canceledByUserId, lobbyGameId)` from
   `cancelGame`/`cancelAllChallenges`. `NotificationService` listens: deletes
   `INVITE_TO_GAME` notifications tied to the game, and when a challenge was
   cancelled by the challenged user sends a new **`GAME_DECLINED`**
   notification to the creator. `onLobbyGameAccepted` also deletes the
   challenged's `INVITE_TO_GAME` notifications so the bell card doesn't offer
   Accept for a started game.
6. **Migration V21**: widen `notifications_type_check` with `GAME_DECLINED`
   (Hibernate `ddl-auto=update` does not widen CHECK constraints).

Deliberately out of scope: challenge expiry/TTL (the mockup's "expires in
10 min" — no expiry exists anywhere in the lobby flow today), an outgoing-
challenges list, and pushing server-side notification deletions to other
live clients (the STOMP protocol merges by id; a stale panel item is handled
client-side by refresh-on-error).

## Frontend changes (playchess2earn)

- **Lobby feature** (a challenge *is* a lobby game — no new feature):
  `LobbyApi.getIncomingChallenges` → datasource → repository →
  `GetIncomingChallengesUseCase` → `IncomingChallengesController`
  (`Future<List<Game>> build()`, optimistic `accept`/`decline` via the
  existing accept/cancel use cases, refresh-on-error). Exposed to other
  features via `lobby/integration/challenges.dart`
  (`incomingChallenges…` provider handle + `refreshIncomingChallenges(ref)`).
- **Notifications feature**: new `gameDeclined` wire+domain enum value,
  mapper case, informational tile ("{nickname} declined your challenge" +
  game row), i18n. `NotificationsController` refreshes incoming challenges
  when `inviteToGame`/`gameAccepted`/`gameDeclined` arrive and after bell
  accept/decline of `inviteToGame` (same pattern as `_refreshFriendsFor`).
  Expose a dismiss hook so other surfaces can drop a challenge's bell card
  locally (mirrors `dismissFriendshipRequest`).
- **Profile panel** (`ChallengesCard` in `overview_rail.dart`): swap demo
  data for the real provider. Item shows challenger nickname + rating,
  variant/speed label + time control, stake; Accept → accept + navigate to
  `/{gameId}`; Decline → optimistic removal. Failure (challenge cancelled
  meanwhile) → snackbar + refresh. Card hides when the list is empty; stays
  own-profile-only.
- **Players table**: `PlayerActions` → `ConsumerWidget`; hide the Challenge
  button when `player.id == currentUser.id`; otherwise open the challenge
  dialog.
- **Create-game feature**: compact `ChallengeDialog`
  (`presentation/dialogs/`): variant, time control, stake; submit via new
  `CreateChallengeGameUseCase` (`draft.copyWith(type: .challenge,
  nicknameToChallenge: …)`); success snackbar, backend errors surfaced
  (duplicate challenge, insufficient balance). Exported through
  `create_game/integration/` for the players feature.

## Data flow

```
Players row → ChallengeDialog → POST /lobby (CHALLENGE)
  → stake reserved, INVITE_TO_GAME → challenged's bell + profile panel
Panel/bell Accept → PUT /lobby/{id}/accept (or /notification/{id}/accept → same path)
  → stake reserved, game starts → accepter navigates to /{id};
    creator gets GAME_ACCEPTED (tile → join); INVITE card cleaned up
Panel/bell Decline → DELETE /lobby/{id} (or notification decline → same path)
  → refund → creator gets GAME_DECLINED; INVITE card cleaned up
```
