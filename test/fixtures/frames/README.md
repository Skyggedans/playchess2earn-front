# Game frame fixtures

Each fixture is a recorded (or synthesized) sequence of the messages the
server published to `/topic/game/{id}` for one game — the complete input the
client's board was built from. `test/features/game/frame_replay_test.dart`
feeds every fixture in this directory through the real
`StompClientChannel → GameStateFeed` and checks invariants after each frame.

The line format is owned by the backend: see
`playchess2earn-back/docs/frames.md` and `RecordedFrame.kt`. In short:

```
{"t":1789573095480,"node":"pc2e-1","dest":"/topic/game/9je9uqI5","frame":{…}}
```

`frame` is the payload exactly as it went over the wire (`StompGameDto` or
`StompGameShortDto`; a `StompExceptionDto` when `dest` ends in `/errors`).
The harness classifies a frame by what it carries — `full` when it has `m`/`l`,
`short` otherwise, `error` by destination — the line does not say.

## Files

| File | Content |
|---|---|
| `<gameId>.jsonl` | the frames, one per line, in publication order |
| `<gameId>.manifest.json` | what the harness needs to know about the fixture |

## Manifest

```json
{
  "gameId": "9je9uqI5",
  "origin": "synthesized",
  "me": "A K",
  "expect": {
    "status": "TIMEOUT",
    "winnerSide": "BLACK",
    "currentRoundNumber": 2,
    "plies": 18,
    "whitePlayerScore": 0,
    "blackPlayerScore": 1
  },
  "notes": "Round 2 of a rematch. The evaluation frame after 18…Qxf3+ repeats lm; before 99966b1d the client replayed it as 19.Qxf3 and white had no legal move."
}
```

| Key | Meaning |
|---|---|
| `origin` | `recorded` — captured live by the backend's `FrameRecorder`; `synthesized` — produced from the stored game by `FrameSequenceGenerator` (no real delays, drops or reconnects) |
| `me` | the nickname the replay signs in as; absent = spectator |
| `expect` | the state after the last frame of the unpermuted run; keys mirror the wire (`status` and `winnerSide` as wire enums, `plies` = ply count of the current round, `pockets` = both hands as a crazyhouse FEN's ninth segment writes them, `""` for none, `ownSide` = the side `me` has in the last round, a wire enum) |
| `notes` | why this fixture exists — the incident, the ticket |

## Getting a fixture

```
scripts/pull-frames.sh <gameId> [--synthesized] > test/fixtures/frames/<gameId>.jsonl
```
(in the backend checkout; needs `PC2E_ADMIN_TOKEN`). Before committing a
fixture from production, strip anything personal from the `l` (lobby) of the
full frames: `creator`, player e-mails, `lastSeenAt`; nicknames stay.

Fixtures are small (50–200 KB); no LFS.
