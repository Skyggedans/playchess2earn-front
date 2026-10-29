# The game-rules contract — client side

The rules of a game that a redesign of a screen must not change by accident,
and the test in this repository that pins each one. The wording of a rule is
owned by the backend repository's `docs/game-rules.md` (the same ids, the
backend column, the policy and the list of gaps); this file is the client's
half of that table.

- A contract test's name starts with its rule id (`GR-FRAME-01: …`) and its
  file carries `@Tags(['game-rules'])` + `library;` at the top, so
  `flutter test --tags game-rules` runs the contract alone, in seconds. The
  tagged files may hold ordinary tests too; the prefix is what makes one a
  contract test.
- `test/game_rules_contract_test.dart` keeps this table and the tests in
  step: a row whose test is missing or renamed, a `GR-…:` test with no row,
  an id on two tests, or a prefixed test in an untagged file, all fail.
- A contract test may be extended. It may not be deleted, weakened or renamed
  away from its rule; when a rule genuinely changes, its row here — and in the
  backend's copy — changes in the same commit.
- `—` means the rule is pinned on the server only.

| ID | Rule | Test file | Test |
|---|---|---|---|
| GR-CLOCK-01 | No clock runs until both sides have made their first move. | test/features/game/clock_start_test.dart | `black's clock waits for black's own first move too` |
| GR-CLOCK-02 | Only the side to move is on the clock, counting down from the value the frame carried, measured from when the frame landed. | test/features/game/clock_start_test.dart | `once both have moved, the side to move is on the clock` |
| GR-CLOCK-03 | Giving time (+15 s) credits the opponent's clock, never your own. | — | — |
| GR-CLOCK-04 | A timer deadline settles nothing on a board that is no longer in progress; it is dropped, never carried into the next round. | — | — |
| GR-CLOCK-05 | Giving time is additive: every delivered gift counts, at most five per player per round, and the client asks once per answer. | test/features/game/game_controls_test.dart | `+15 asks once per answer` |
| GR-CLOCK-06 | A new round starts with nothing of the last one's clock: no deadline and no grace window carry over, and a deadline on a board whose clock has not started settles nothing. | — | — |
| GR-CLOCK-07 | In every round with a clock each side has 30 s (`GAME_FIRST_MOVE_TIMEOUT`) for its first move, not counting the time the maintenance wall was up (GR-CLOCK-09); past it the round is voided — both stakes back, nothing rated or scored — and the cancel penalty and a reputation hit are the no-show's alone. A board without a clock has no such deadline. | test/features/game/game_ending_text_test.dart | `a first move never made says whose it was` |
| GR-CLOCK-08 | Both players see a countdown to the first move that is due: the frame carries its deadline (`fmd`) and the window (`fmw`), and the client counts down only while fewer than two plies are on the board, never from more than the window. | test/features/game/turn_banner_test.dart | `counts down to the first move that is due, never from more than the window` |
| GR-CLOCK-09 | The maintenance wall stops every clock: while it is up, and for the resume grace after it (`MAINTENANCE_RESUME_GRACE`, 30 s), no move clock, grace window or first-move deadline runs, so nobody loses on time or by disconnect behind it, and afterwards both sides have the time they had when it went up. | — | — |
| GR-CLOCK-10 | A move that arrives when the mover's time has already run out — the time on the last ply minus the time since it, less the maintenance wall's (GR-CLOCK-09), at zero or below — is not played: the game is lost on time at once, as the timer sweep would settle it, and the increment does not bring a fallen flag back. | — | — |
| GR-CLOCK-11 | Any command that arrives once the side to move has run out of time — a draw offered, accepted or declined, a takeback asked for, granted or declined, time given, a resignation from either side — first loses the game on time for that side, as the sweep would, and is then refused: nothing it would have done (a draw, a takeback that puts both clocks back, +15 s) brings a fallen flag back. | — | — |
| GR-CLOCK-12 | A flag is judged by the clock of the saved game: the side on move and its time come from the game, never from a cache, so a move already made never loses on the time it reset; after a takeback that clock runs from the ply taken back to, as the frames show it, so the time spent on the move undone and on agreeing to it is not given back. | — | — |
| GR-CLOCK-13 | A flag against a side that cannot mate by any series of legal moves is a draw, not a win (FIDE 6.9): wherever the flag is settled — the sweep, a move or a command after it — the saved game's board is asked, by scalachess's rule for the variant, whether the side whose flag stands can still mate, and if it cannot the round ends a draw (`TIMEOUT_INSUFFICIENT_MATERIAL`) with no winner: both stakes back, half a point each, nothing for the series score. A lone king cannot mate; in crazyhouse a side always can. | test/features/game/game_ending_text_test.dart | `a flag against a side that cannot mate reads as a draw, and says whose flag fell` |
| GR-ROUND-01 | A rematch is a question about a finished board: it cannot be offered while the board is still being played. | — | — |
| GR-ROUND-02 | An aborted board is not replayed. | test/features/game/info_bar_rematch_control_test.dart | `an aborted board has no rematch to offer` |
| GR-ROUND-03 | Every real conclusion — checkmate, timeout, draw, resignation, forfeit — can be replayed, on any board but an arena one (GR-ROUND-09). | test/features/game/result_popup_test.dart | `a played game offers the analysis and a rematch` |
| GR-ROUND-04 | A rematch cannot be confirmed twice. | — | — |
| GR-ROUND-05 | A new round starts with nothing left over from the last one: no ending, no settlement. | test/features/game/merge_game_state_update_test.dart | `a new round carries nothing of how the last one ended` |
| GR-ROUND-06 | Each round carries its own ending, never the series' current one. | test/features/game/game_round_ending_test.dart | `a past round is projected with its own ending, not the current one` |
| GR-ROUND-07 | A frame from a round the board has already left is dropped. | test/features/game/game_state_feed_test.dart | `a frame from a round the board has already left is dropped` |
| GR-ROUND-08 | A staked series has a finite number of rematches; a casual one is never capped. | — | — |
| GR-ROUND-09 | An arena board is not rematched: the arena pairs the players again, and a pairing is counted once. | test/features/game/result_popup_test.dart | `an arena board offers no rematch` |
| GR-ROUND-10 | On an arena board a player who does not make their first move in time, or is gone before both sides have moved, loses the pairing — unrated, with no cancel penalty. | — | — |
| GR-ROUND-11 | Colours alternate: round 1 is played as the lobby seated it and every rematch swaps the seats — the new white moves first, on the first-move deadline and the clock, and each player's score goes with them. | test/features/game/seat_swap_test.dart | `when a rematch swaps the seats, the player who was black plays white` |
| GR-SCORE-01 | A decisive round — a forfeit included — credits exactly one win to the player who won it, whichever colour they had; a voided round credits nobody. | test/features/game/seat_swap_test.dart | `a player's wins stay beside their name when the seats swap` |
| GR-SCORE-02 | The frame that ends a round carries the series score. | test/features/game/merge_game_state_update_test.dart | `the frame that ends a round brings the series score with it` |
| GR-SCORE-03 | A decisive staked game pays the pot to the winner minus the rake and consumes the loser's stake. | — | — |
| GR-SCORE-04 | A draw refunds both stakes and takes no rake. | — | — |
| GR-SCORE-05 | What a round settled for is final: a second settlement pays nothing, a later frame wipes nothing. | test/features/game/merge_game_state_update_test.dart | `a later frame cannot wipe what the game settled for` |
| GR-SCORE-06 | An aborted game refunds both stakes in full, takes no rake, and says so. | test/features/game/payout_breakdown_test.dart | `an aborted game still says where the stake went` |
| GR-SCORE-07 | A game is rated when money is on it or a tournament holds the money; the client reads the server's flag, never `stake > 0`. | test/features/user/recent_game_mapper_test.dart | `a free tournament game is rated, because the server said so` |
| GR-SCORE-08 | Every round of a staked series is played for its stake: a rematch escrows both stakes before the board opens, after the checks a join runs for both players (all but the jurisdiction: a series keeps its first round's admission, EG-491), and is refused — to the player it is about — when either may not stake. | test/features/game/result_popup_test.dart | `a staked rematch the player cannot cover says what is missing` |
| GR-SCORE-09 | Each round keeps what it settled for: the rematch that opens the next round clears the game's settlement, never the round's, and a verdict refunds the round its case names (a case opened before cases named their round: the latest that settled). | — | — |
| GR-SCORE-10 | A draw credits neither side: every total — the series score and both head-to-head rows, this match and all meetings — counts wins only. | test/features/game/head_to_head_test.dart | `both totals are wins, whole numbers, and a drawn board adds to neither` |
| GR-SCORE-11 | A round won by a player a fair-play verdict found guilty counts in neither the series score nor head-to-head, and stays listed with a mark; overturned on appeal, it counts again. | test/features/game/head_to_head_test.dart | `an annulled round stays listed with its mark, and counts in neither total` |
| GR-SCORE-12 | Two rated games of one player that end at the same moment both count: the category counts both, and the second is settled from the rating the first left. | — | — |
| GR-SCORE-13 | A fair-play verdict, or its overturn, and a command on the same game never undo each other's part of the series score: the command neither writes back nor frames the score it read before the verdict, and the verdict counts a round decided while it recounted. | — | — |
| GR-FRAME-01 | Evaluation, terminal and offer frames repeat the last move; a move the board already holds is never played again. | test/features/game/apply_move_or_undo_test.dart | `a frame that repeats the last move leaves the board alone` |
| GR-FRAME-02 | The board is held to the server's FEN: a board that drifted is undone to the frame and reported once. | test/features/game/board_desync_test.dart | `is undone back to the frame and reported once` |
| GR-FRAME-03 | A frame the board cannot be brought level with asks the server for a snapshot, once per ply. | test/features/game/board_desync_test.dart | `asks the server for a snapshot, once per ply` |
| GR-FRAME-04 | A snapshot with more moves than the board replays exactly the missing plies, in order. | test/features/game/game_state_feed_test.dart | `a snapshot with more moves than the board replays the missing plies` |
| GR-FRAME-05 | The server is the referee: a move it accepted is played even when the client engine calls it illegal. | test/features/game/apply_move_or_undo_test.dart | `that bishop holds illegal is still played` |
| GR-FRAME-06 | A short frame never wipes the fields it omits. | test/features/game/merge_game_state_update_test.dart | `the grace window and rake rate survive a frame that omits them` |
| GR-FRAME-07 | A round starts from the position the server drew, and only a board that has not moved takes it. | test/features/game/apply_move_or_undo_test.dart | `leaves a board that already holds a move alone` |
| GR-FRAME-08 | A status this build does not know does not drop the frame: the last known status stays and the rest of the frame is applied. | test/features/game/merge_game_state_update_test.dart | `a frame without a status keeps the last one` |
| GR-FRAME-09 | The game row alone rebuilds the board: a takeback rewinds the recorded moves as well as the position. | — | — |
| GR-FRAME-10 | A snapshot names the position the round started from, so a board joining mid-round can be rebuilt on the rank the server drew. | test/features/game/board_desync_test.dart | `a mid-round snapshot seeds the board from the start position it names` |
| GR-FRAME-11 | A granted takeback takes exactly the last ply off the board: the REVERT_MOVE frame undoes one move, and the snapshot that repeats it undoes nothing more. | test/features/game/takeback_test.dart | `a takeback frame takes exactly the last ply off the board` |
| GR-FRAME-12 | A board subscription is answered with the board as it stands, on that subscription alone: the players and the rest of the room are sent nothing. | — | — |
| GR-FRAME-13 | A round's START frame does not wait for the video service: the table is told the round has started before its room and recording are asked for, so a LiveKit that hangs costs the round its video, never the new white's first-move deadline. | — | — |
| GR-FRAME-14 | The frame that ends a round does not wait for the video service either: the recording is stopped and the room deleted on a thread of their own, never on the commit that tells the table. | — | — |
| GR-INTER-01 | A command whose write lost the race is refused as GAME_STATE_STALE and the current frame is republished. | test/features/chat/chat_error_test.dart | `a command refused as stale has a name` |
| GR-INTER-02 | A refused command reaches only the player who sent it, on their own `/topic/user/{id}/game/errors` — never the opponent or the spectators — and does not kill the frame feed. | test/features/game/game_state_feed_test.dart | `a move frame after a refused command is still applied` |
| GR-INTER-03 | The sender of an offer cannot accept it; they may withdraw it. | test/features/game/info_bar_rematch_control_test.dart | `my own offer turns the button into Withdraw` |
| GR-INTER-04 | While an offer stands, no second one can be sent. | test/features/game/draw_offer_test.dart | `the half button is locked while an offer is on the table` |
| GR-INTER-05 | An accepted draw ends the game by agreement and names who proposed it. | — | — |
| GR-INTER-06 | A draw decline needs a standing offer and cannot touch a finished board. | — | — |
| GR-INTER-07 | A spectator is never asked to answer an offer. | test/features/game/draw_offer_test.dart | `a spectator has no offer to answer` |
| GR-INTER-08 | An interaction delivered twice is applied once: the second delivery is refused before it writes anything. | — | — |
| GR-INTER-09 | A move delivered twice is applied once: the second delivery is refused before it writes anything. | — | — |
| GR-INTER-10 | Only the player whose turn it is may move. | — | — |
| GR-INTER-11 | A move names its ply; a move for a ply the board is not at is refused. | test/features/game/game_command_ply_test.dart | `a move names its ply` |
| GR-INTER-12 | A move made over a standing offer declines it. | — | — |
| GR-INTER-13 | A finished board carries only a rematch offer: a stale draw or takeback offer never blocks a rematch. | test/features/game/result_popup_test.dart | `a finished board that kept my draw offer's name still offers a rematch` |
| GR-INTER-14 | A resignation is accepted on any board under way — over a standing draw or takeback offer, and after a takeback — and the offer falls with it; a board still at START is aborted, not resigned. | test/features/game/game_controls_test.dart | `the flag stays offered while an offer stands` |
| GR-INTER-15 | A board can be aborted only while fewer than two plies are on it; a takeback that leaves more does not reopen the abort. | test/features/game/game_controls_test.dart | `the abort is not offered once both have moved, takeback or not` |
| GR-INTER-16 | A refusal about one player's stake reaches that player alone, on their own error topic; the opponent and the spectators never see it. | test/features/game/game_errors_provider_test.dart | `a stake refusal is read from the player's own topic` |
| GR-INTER-17 | An answer to an offer names the offer it answers; an answer naming another offer than the one standing is refused before it writes anything. | test/features/game/game_command_echo_test.dart | `an answer names the offer it answers` |
| GR-INTER-18 | Every command names the round it was sent in; one for a round the board has left — a resignation, an abort, a gift of time, an accepted rematch, a move — is refused before it writes anything. | test/features/game/game_command_echo_test.dart | `every command names the round it was sent in` |
| GR-INTER-19 | A granted takeback takes back exactly the last ply — in the record, on the board and on the clocks — however soon it comes after that ply. | — | — |
| GR-INTER-20 | A move is judged on the saved game's position: a cached board that lags behind it or runs ahead of it is rebuilt from the game's moves, and the move is played on that. | — | — |
| GR-INTER-21 | On an untimed board, a move has nudged the player now on move by the time the move is accepted: the nudge commits with the move, never left for a resubmission minutes later. | — | — |
| GR-PRES-01 | A player's last session dropping arms one grace window in every live game they sit in. | test/features/game/game_deadline_test.dart | `the grace window binds when it ends before the flag falls` |
| GR-PRES-02 | Coming back before the window expires cancels the forfeit; nothing counts down against a connected player. | test/features/game/game_deadline_test.dart | `nothing counts down while the player is connected` |
| GR-PRES-03 | The clock keeps running while offline: a flag that falls before the window is the deadline. | test/features/game/game_deadline_test.dart | `a short clock beats the grace window` |
| GR-PRES-04 | An expired grace window, once both sides have moved, ends the game as a forfeit won by the side still at the board, settled like any loss (before that, GR-PRES-11). | test/features/game/game_ending_text_test.dart | `checkmate, timeout, disconnect and abort each say what they are` |
| GR-PRES-05 | A late forfeit never overwrites a game that already ended. | — | — |
| GR-PRES-06 | A win by abandonment may be claimed only by a player at the board, and only once the window has run out. | test/features/game/connection_states_test.dart | `the claim is locked until their window runs out` |
| GR-PRES-07 | A stale game is voided with both stakes refunded, and nobody is blamed for the platform's own outage. | — | — |
| GR-PRES-08 | Service accounts play only each other. | — | — |
| GR-PRES-09 | A locked account cannot sit at a board. | test/app/router/lock_gate_test.dart | `every route that leads to a seat is covered` |
| GR-PRES-10 | A finished game is live for neither seat: the grace windows and the running-games list see only the games a player is still playing. | — | — |
| GR-PRES-11 | A player gone past the grace window before both sides have moved voids the round against them, as a first move never made does (GR-CLOCK-07): nothing was played, so nothing is lost, and the player who stayed pays nothing. The window does not run while the maintenance wall is up (GR-CLOCK-09). | test/features/game/game_ending_text_test.dart | `a round voided by a player gone says whose it was` |
| GR-PRES-12 | A board seats one opponent: of two players accepting it at the same moment, one sits down and the other is refused before any money moves. | — | — |
| GR-PRES-13 | A player whose replica crashed is disconnected like any other: once the crash is found, within 45 s, their grace window opens if no other session holds them, and a session of a dead replica keeps nobody online. | — | — |
| GR-PRES-14 | An arena seats a player at one open board at most: two pairing ticks of one arena never run at once, on any replica and however long a tick takes. | — | — |
| GR-PRES-15 | A board's game starts once, and only while the accepted board waits for it: a start that comes round again (after its game was made, for a board no longer accepted, or for one that is gone) starts nothing. An accepted board with no game still gets one, however late: its stakes wait in escrow for a game to settle or void them. | — | — |
| GR-PRES-16 | An arena's opening starts every board's game and tells both its players, however many boards open together: no board's start and no player's notice is turned away for want of room. | — | — |
| GR-PRES-17 | In a Full game outside tournaments each player has 30 s from the round's recording start to have every required source live (published and unmuted): camera and microphone, and the screen too when they declared it capable. After that a required source down arms a 30 s lapse that its return clears, and a lapse that runs out loses the game to the opponent (CAPTURE_LOST). Before both sides have moved it voids the round against the lapsed player instead (GR-PRES-11). Both seats lapsed when the first lapse falls due void the round and refund both. No lapse runs while the room cannot be read or the round is not being recorded, and a seat with a disconnect window gives way to it. | test/features/game/capture_lapse_banner_test.dart | `a lapsed capture counts down to the deadline the frame carries, for the player who must restore it and for the opponent` |
| GR-PRES-18 | A player holds at most one Full seat outside tournaments: a Full board they posted or challenged with that still waits, a Full matchmaking search or offer, or a Full game they sit at that is being played or about to start. A second Full create, accept, search or rematch is refused — the create, accept or search with 409 FULL_TABLE_HELD — before any money moves, and of two at the same moment exactly one goes through. Off tables are not limited. | test/features/lobby/lobby_join_capture_test.dart | `a second recorded seat is refused in its own words and nothing is seated` |
| GR-DROP-01 | A drop is played only on a Crazyhouse board; on any other it is refused before anything is written. | test/features/game/board_pocket_test.dart | `a board that is not crazyhouse has no hand to drop from` |
| GR-DROP-02 | A drop needs the piece in the dropper's hand and an empty square, never puts a pawn on the first or last rank, and must answer a check like any move; anything else is refused before anything is written. | test/features/game/bishop_move_maps_test.dart | `the board offers a drop only where the rules allow one` |
| GR-DROP-03 | A drop travels as scalachess writes it — `u` and `s` are `P@e4`, `t` is its square, `d` is true and there is no `f` — and the round's own record plays it again. | test/features/game/game_command_wire_test.dart | `a drop goes out the way scalachess writes it` |
| GR-DROP-04 | Every frame after a drop repeats it under the drop's own ply number, and a board that already holds that ply drops nothing more. | test/features/game/frame_replay_test.dart | `a crazyhouse series whose every drop is repeated replays each drop once` |
| GR-DROP-05 | A capture puts the piece in the capturer's hand; a captured promoted piece goes back as a pawn. | test/features/game/bishop_move_maps_test.dart | `a capture puts the piece in the capturer's hand, and a promoted one goes back as a pawn` |
| GR-DROP-06 | The hands are part of the board the client is held to: hands that disagree with the frame's FEN are a desync, repaired and reported like the ranks. | test/features/game/board_desync_test.dart | `whose hands disagree with the frame is out of sync` |
| GR-DROP-07 | A drop that mates ends the round as checkmate; a side left with only drops to play is neither stalemated nor out of moves. | test/features/game/raw_board_drops_test.dart | `a side with only drops to play drops a piece from the hand` |
| GR-DROP-08 | A granted takeback of a drop puts the piece back in the hand. | test/features/game/takeback_test.dart | `a takeback of a drop puts the piece back in the hand` |
