import 'package:flutter/foundation.dart';

/// Stable handles on the controls the end-to-end test drives.
///
/// One place for the app and the tests (widget tests and the Patrol web test
/// under `patrol_test/`) to share, in `core` so any feature can label its own
/// widgets without importing another feature's presentation. A key here is a
/// contract: rename or move the widget, keep the key on it.
///
/// The first-game flow, with the finder for each step (Patrol `$`).
///
/// **Run the whole test with `SettlePolicy.noSettle`** —
/// `patrolTest(..., config: const PatrolTesterConfig(settlePolicy:
/// SettlePolicy.noSettle))`. The lobby and the game page never settle (the
/// lobby ticks every second, the game clocks every half second), so Patrol's
/// default `trySettle` burns its whole timeout after every action there, and
/// on the game page that is fatal: settling after the resign flag pumps
/// through the confirmation's five-second countdown, which withdraws it, and
/// the Send tap then times out. Under `noSettle` every action still first
/// waits (up to `visibleTimeout`) for its target to be visible, so waiting is
/// done by the next finder, not by settling. `game_controls_test.dart` runs
/// the resign steps below exactly as written, and pins the trap.
///
/// 1. Signed-out start: `/` redirects to `/welcome`.
///    `await $(E2eKeys.signInEntry).tap();` — the header's "Sign in". It sits
///    in the landing's own nav and in the app shell's header, so on a page
///    that shows both it can match twice; `tap()` takes the first visible.
///    (A test holding the container can equally
///    `container.read(routerProvider).go('/signin')`.)
/// 2. `/signin`:
///    `await $(E2eKeys.signInEmail).enterText(email);`
///    `await $(E2eKeys.signInPassword).enterText(password);`
///    `await $(E2eKeys.signInSubmit).tap();`
///    A finished-onboarding account lands on `/`, the home page, whose lobby
///    board lists the waiting public games — no further navigation.
/// 3. The lobby row of black's game, found by the creator's nickname (the id
///    is the server's, unknown when the test is compiled):
///    `await $(E2eKeys.lobbyJoin(blackNickname)).waitUntilExists();`
///    `await $(E2eKeys.lobbyJoin(blackNickname)).scrollTo(step: 300).tap();`
///    The wait covers sign-in's navigation and the lobby's first fetch (the
///    rows are a plain column, built whether on screen or not); `scrollTo`
///    then drags the first `Scrollable` on the page — pass `view:` if that
///    is not the page. The key sits on the row's Join button, one per row,
///    never on siblings, so it cannot collide; it names one row as long as
///    black has one waiting game on the page, which the black script
///    arranges (add `.first` if a run ever leaves two). Your own row offers
///    Boost instead, never this key. Joining navigates to `/<gameId>`:
///    `await $(const ValueKey('board-container')).waitUntilVisible();`
/// 4. Resign after the moves (the flag is enabled once both sides have moved):
///    `await $(E2eKeys.gameResign).tap();`
///    `await $(E2eKeys.gameResignConfirm).tap();` — within five seconds, the
///    confirmation withdraws itself after that; with `noSettle` the second
///    tap follows the first at once.
///    Both live in the game controls, which every layout shows (beside the
///    move list, or under the compact move bar on a phone). Give the browser
///    a desktop-size window so they are on screen without scrolling; `tap()`
///    only waits for a target to become visible, it does not scroll to it.
/// 5. The ending: `await $(E2eKeys.gameResult).waitUntilVisible();` and then
///    `$(E2eKeys.gameResult).$(t.game.result.youLost)` for the headline.
abstract final class E2eKeys {
  /// The header's "Sign in" button, shown to a signed-out visitor.
  static const signInEntry = ValueKey<String>('e2e-sign-in-entry');

  /// The sign-in page's e-mail field.
  static const signInEmail = ValueKey<String>('e2e-sign-in-email');

  /// The sign-in page's password field.
  static const signInPassword = ValueKey<String>('e2e-sign-in-password');

  /// The sign-in page's password submit button.
  static const signInSubmit = ValueKey<String>('e2e-sign-in-submit');

  /// The sign-up page's e-mail field.
  static const signUpEmail = ValueKey<String>('e2e-sign-up-email');

  /// The sign-up page's username field.
  static const signUpNickname = ValueKey<String>('e2e-sign-up-nickname');

  /// The sign-up page's password field.
  static const signUpPassword = ValueKey<String>('e2e-sign-up-password');

  /// The sign-up page's second password field, which must match the first.
  static const signUpConfirmPassword = ValueKey<String>(
    'e2e-sign-up-confirm-password',
  );

  /// The sign-up page's "I agree to the terms" box.
  static const signUpAgreeTerms = ValueKey<String>('e2e-sign-up-agree-terms');

  /// The sign-up page's "I am an adult" box.
  static const signUpConfirmAdult = ValueKey<String>(
    'e2e-sign-up-confirm-adult',
  );

  /// The sign-up page's "Create account" button.
  static const signUpSubmit = ValueKey<String>('e2e-sign-up-submit');

  /// The first-steps page a new account is taken to.
  static const onboardingPage = ValueKey<String>('e2e-onboarding-page');

  /// A tournament page's Join, in any of its wordings (free, with a fee,
  /// late).
  static const tournamentJoin = ValueKey<String>('e2e-tournament-join');

  /// The same button once the viewer has a seat: Leave.
  static const tournamentLeave = ValueKey<String>('e2e-tournament-leave');

  /// The Join button on the lobby row of the game [creatorNickname] waits in.
  static ValueKey<String> lobbyJoin(String creatorNickname) =>
      ValueKey<String>('e2e-lobby-join:$creatorNickname');

  /// Goes through with joining a recorded lobby game, in the sheet that says
  /// what is recorded; the browser's prompts follow this press.
  static const lobbyRecordedJoinConfirm = ValueKey<String>(
    'e2e-lobby-recorded-join-confirm',
  );

  /// Declines that sheet: nothing is asked for and nobody is seated.
  static const lobbyRecordedJoinCancel = ValueKey<String>(
    'e2e-lobby-recorded-join-cancel',
  );

  /// The game controls' resign flag.
  static const gameResign = ValueKey<String>('e2e-game-resign');

  /// The Send button of the resign confirmation the flag opens.
  static const gameResignConfirm = ValueKey<String>('e2e-game-resign-confirm');

  /// The root of the result card shown once the game has ended.
  static const gameResult = ValueKey<String>('e2e-game-result');

  /// The result card's Rematch button: offers one, or accepts the opponent's
  /// standing offer — the same button, whichever the card is showing.
  static const gameRematch = ValueKey<String>('e2e-game-rematch');

  /// The series score on the result card of a casual game (`1 – 2`).
  static const gameSeriesScore = ValueKey<String>('e2e-game-series-score');

  /// The game controls' take-back arrow, shown once both sides have moved.
  static const gameTakeback = ValueKey<String>('e2e-game-takeback');

  /// The Send button of the take-back confirmation the arrow opens.
  static const gameTakebackConfirm = ValueKey<String>(
    'e2e-game-takeback-confirm',
  );

  /// The game controls' half button: offers a draw. Sent straight away, unless
  /// the player's "Confirm resign & draw offers" preference is on — the
  /// server's default — in which case it opens [gameOfferDrawConfirm] first.
  static const gameOfferDraw = ValueKey<String>('e2e-game-offer-draw');

  /// The Send button of the draw confirmation the half button opens while
  /// "Confirm resign & draw offers" is on.
  static const gameOfferDrawConfirm = ValueKey<String>(
    'e2e-game-offer-draw-confirm',
  );

  /// The game controls' abort cross, shown only before both sides have moved.
  static const gameAbort = ValueKey<String>('e2e-game-abort');

  /// The settings sidebar's entry for the section at `/settings/<slug>` — on
  /// the vertical card of a wide layout and the horizontal strip of a compact
  /// one alike, since both are the same widget.
  static ValueKey<String> settingsNav(String slug) =>
      ValueKey<String>('e2e-settings-nav:$slug');

  /// A settings switch, named by the field it writes (`premove`). A switch has
  /// no text of its own, so this is the only way to press one.
  static ValueKey<String> settingsToggle(String setting) =>
      ValueKey<String>('e2e-settings-toggle:$setting');

  /// The plate of [nickname]'s seat on the compact tiers — in the bar on a
  /// tablet, hugging the board on a phone.
  static ValueKey<String> gameSeat(String nickname) =>
      ValueKey<String>('e2e-game-seat:$nickname');

  /// [nickname]'s strip while a game is live, lit gold when it is their move
  /// and dimmed while they wait (EG-809) — around the board, in the stacked
  /// header and on the wide header's plates alike — and the gold tint inside
  /// it that carries the colour across from one player to the other.
  static ValueKey<String> gameTurnStrip(String nickname) =>
      ValueKey<String>('e2e-game-turn-strip:$nickname');
  static const gameTurnTint = ValueKey<String>('e2e-game-turn-tint');

  /// [nickname]'s clock plate: filled gold while it is their move, red once
  /// their time runs low, outlined while they wait (EG-809).
  static ValueKey<String> gameTurnClock(String nickname) =>
      ValueKey<String>('e2e-game-turn-clock:$nickname');

  /// The gold glow on the board's edge nearest the player to move (EG-809).
  static const gameBoardTurnGlowTop = ValueKey<String>(
    'e2e-game-board-turn-glow-top',
  );
  static const gameBoardTurnGlowBottom = ValueKey<String>(
    'e2e-game-board-turn-glow-bottom',
  );

  /// The compact tiers' head-to-head chip: the series score, opening the
  /// record of the two players' past boards.
  static const gameH2h = ValueKey<String>('e2e-game-h2h');

  /// The "…" of the compact tiers' game controls: draw, +15 seconds and
  /// move-back, each keyed as on the wide controls.
  static const gameMoreMenu = ValueKey<String>('e2e-game-more-menu');

  /// Rematch / Withdraw / Accept under the result on the post-game card, once
  /// the game is over and the result card is closed — on every tier (EG-799).
  static const gameBarRematch = ValueKey<String>('e2e-game-bar-rematch');

  /// The summary row at the top of a finished game's review: the AI recap
  /// of the round and the way into the thread about the whole game (EG-806).
  static const reviewSummary = ValueKey<String>('e2e-review-summary');

  /// Opens the thread about the whole game, in the summary row.
  static const coachAskGame = ValueKey<String>('e2e-coach-ask-game');

  /// Ask coach on the move at [ply]: beside a flagged move's better move, or
  /// on a sound move once it is hovered or on the board.
  static ValueKey<String> coachAsk(int ply) => ValueKey('e2e-coach-ask-$ply');

  /// The open thread with the coach — about the move at [ply], or about the
  /// whole game when null.
  static ValueKey<String> coachThread(int? ply) =>
      ValueKey('e2e-coach-thread-${ply ?? 'game'}');

  /// The open thread's question field — shown to a signed-in player only.
  static const coachInput = ValueKey<String>('e2e-coach-input');

  /// The offer to unlock more questions once none are left (EG-807).
  static const coachUnlock = ValueKey<String>('e2e-coach-unlock');

  /// The phone's review card under a finished game's board, and its
  /// Review / Chat switch (`review`, `chat`).
  static const gameReviewCard = ValueKey<String>('e2e-game-review-card');
  static ValueKey<String> gameReviewTab(String tab) =>
      ValueKey('e2e-game-review-tab-$tab');

  /// The phone's info bar and board above the review card.
  static const gameBoardSection = ValueKey<String>('e2e-game-board-section');

  /// The small board stuck to the top of a phone's review once the big one
  /// has scrolled away, and the board in it, which takes the page back up.
  static const gameReviewStickyBoard = ValueKey<String>(
    'e2e-game-review-sticky-board',
  );
  static const gameReviewStickyBoardTap = ValueKey<String>(
    'e2e-game-review-sticky-board-tap',
  );

  /// Sends the question typed into [coachInput].
  static const coachSend = ValueKey<String>('e2e-coach-send');

  /// Asks the open thread's question by voice, and stops listening while it
  /// listens — shown only where the browser can hear speech (EG-897).
  static const coachMic = ValueKey<String>('e2e-coach-mic');

  /// Reads a coach answer aloud, and stops it while it is read (EG-897).
  static const coachReadAloud = ValueKey<String>('e2e-coach-read-aloud');

  /// Reads the AI recap of the round aloud (EG-897).
  static const coachRecapReadAloud = ValueKey<String>(
    'e2e-coach-recap-read-aloud',
  );

  /// The AI analysis unlock panel of a finished round (EG-807).
  static const analysisUnlock = ValueKey<String>('e2e-analysis-unlock');

  /// Spends a credit on the round: unlocks it, or adds ten questions.
  static const analysisUnlockSpend = ValueKey<String>(
    'e2e-analysis-unlock-spend',
  );

  /// Opens the credit packs from the unlock panel.
  static const analysisUnlockBuy = ValueKey<String>('e2e-analysis-unlock-buy');

  /// The wallet's AI analysis credits section (EG-807).
  static const analysisCredits = ValueKey<String>('e2e-analysis-credits');

  /// Buys one credit pack — keyed by the pack's id.
  static ValueKey<String> analysisCreditPackBuy(String packId) =>
      ValueKey<String>('e2e-analysis-credit-pack-$packId');

  /// Confirms a credit pack purchase.
  static const analysisCreditPurchaseConfirm = ValueKey<String>(
    'e2e-analysis-credit-purchase-confirm',
  );

  /// The cross at the top right of the result card shown once the game has
  /// ended; Escape and a tap on the dimmed page around it close it too.
  static const gameResultClose = ValueKey<String>('e2e-game-result-close');

  /// The tablet's collapsed move row: opens the full move table.
  static const gameMovesExpand = ValueKey<String>('e2e-game-moves-expand');

  /// The expanded move table's way back to the single row.
  static const gameMovesCollapse = ValueKey<String>('e2e-game-moves-collapse');

  /// The compact info bar's recording chip: On, or Off for a game nobody
  /// records.
  static const gameRecChip = ValueKey<String>('e2e-game-rec-chip');

  /// The compact info bar's Hide/Show: hides both camera feeds on this screen
  /// only, while recording and publishing keep running.
  static const gameHideVideo = ValueKey<String>('e2e-game-hide-video');

  /// A player's Spectators can see me, next to Hide: the wide video panel's
  /// switch, or the compact bar's icon. One key for both, since the two are
  /// never mounted together.
  static const gameSpectatorAccess = ValueKey<String>(
    'e2e-game-spectator-access',
  );

  /// Turns the board around on the compact tiers, where the move card that
  /// carries the wide layout's flip is not mounted (EG-568).
  static const gameFlipBoard = ValueKey<String>('e2e-game-flip-board');

  /// The media overlay's Mute/Unmute for the opponent's sound, on this screen.
  static const gameMuteOpponent = ValueKey<String>('e2e-game-mute-opponent');

  /// The "You muted …" pill under the compact bar: a tap unmutes.
  static const gameUnmuteOpponent = ValueKey<String>(
    'e2e-game-unmute-opponent',
  );

  /// The media overlay's close button.
  static const gameMediaClose = ValueKey<String>('e2e-game-media-close');

  /// Share again on the red banner of a Full game whose capture lapsed, or is
  /// not shared yet: asks for what is missing in its click.
  static const gameRestoreCapture = ValueKey<String>(
    'e2e-game-restore-capture',
  );

  /// A crazyhouse hand's slot for [role] (`pawn` … `queen`) of [side]
  /// (`white`/`black`): drag it onto a square, or tap it and then the square.
  static ValueKey<String> pocketSlot(String side, String role) =>
      ValueKey<String>('e2e-pocket:$side:$role');

  /// The count on a hand's slot; absent while the hand holds none of it.
  static ValueKey<String> pocketCount(String side, String role) =>
      ValueKey<String>('e2e-pocket-count:$side:$role');

  /// The header menu's "Tournaments" link (desktop width).
  static const navTournaments = ValueKey<String>('e2e-nav-tournaments');

  /// The Challenge button on one friend's row of a profile's Friends tab, one
  /// per row and never on a sibling, so it names the row and nothing else. On
  /// a narrow row it is the same control with its label dropped.
  static ValueKey<String> friendRowChallenge(String nickname) =>
      ValueKey<String>('e2e-friend-row-challenge:$nickname');

  /// One of the self-exclusion card's buttons, by the number of months it
  /// offers; the permanent one is `rgExcludePermanent`.
  static ValueKey<String> rgExcludeOpen(int months) =>
      ValueKey<String>('e2e-rg-exclude-open:$months');

  /// The self-exclusion card's "Permanently…" button.
  static const rgExcludePermanent = ValueKey<String>(
    'e2e-rg-exclude-permanent',
  );

  /// The dialog's confirm button. Present from the moment the dialog opens and
  /// dead until both locks agree, so a test asks whether it is live rather
  /// than whether it is there.
  static const rgExcludeConfirm = ValueKey<String>('e2e-rg-exclude-confirm');

  /// The dialog's way out: a 30-day timeout instead of an exclusion.
  static const rgExcludeTimeoutInstead = ValueKey<String>(
    'e2e-rg-exclude-timeout-instead',
  );

  /// The bookmark star on one row of a profile's game history, one per row.
  static ValueKey<String> gameBookmark(String gameId) =>
      ValueKey<String>('e2e-game-bookmark:$gameId');

  /// The message button on one friend's row — same row, same rule.
  static ValueKey<String> friendRowMessage(String nickname) =>
      ValueKey<String>('e2e-friend-row-message:$nickname');

  /// The band over a brand's group in the tournaments schedule, which leads
  /// to the brand's page. Absent for a brand the organizer only credited.
  static ValueKey<String> lobbyBrandBand(String slug) =>
      ValueKey<String>('e2e-lobby-brand-band:$slug');

  /// One dot of the brand launch page's seven-step rail, numbered from 1.
  /// Tappable only once its step has been passed.
  static ValueKey<String> launchRailStep(int number) =>
      ValueKey<String>('launch-rail-step-$number');

  /// A brand page's promo code: tapping it copies the code.
  static const sponsorPerkCode = ValueKey<String>('e2e-sponsor-perk-code');

  /// "Message" on a brand page's "Behind the sponsor" card: opens a
  /// conversation with the person, or sends a guest to sign in first. Absent
  /// when the person takes messages only from friends.
  static const sponsorPersonMessage = ValueKey<String>(
    'e2e-sponsor-person-message',
  );

  /// "Create tournament" on the same card, shown only to a member of the brand
  /// who can spend its money.
  static const sponsorPersonCreateTournament = ValueKey<String>(
    'e2e-sponsor-person-create-tournament',
  );

  /// The payout line in the sponsor's card on a tournament page: what the
  /// event's missions paid today and in total. Absent while nothing was paid
  /// and the campaign is still open.
  static const tournamentSponsorPayouts = ValueKey<String>(
    'e2e-tournament-sponsor-payouts',
  );

  /// The featured live event on a brand's page: the card over the list, drawn
  /// only while the brand has an arena running.
  static const sponsorFeaturedLive = ValueKey<String>(
    'e2e-sponsor-featured-live',
  );

  /// "Watch" on that card: opens the arena.
  static const sponsorFeaturedWatch = ValueKey<String>(
    'e2e-sponsor-featured-watch',
  );

  /// "Join now" on that card: joins the arena, or sends a guest to sign in.
  /// Absent once the viewer has joined or late entry has closed.
  static const sponsorFeaturedJoin = ValueKey<String>(
    'e2e-sponsor-featured-join',
  );

  /// The "Recent results" card on a brand's page, holding its finished events.
  static const sponsorRecentResults = ValueKey<String>(
    'e2e-sponsor-recent-results',
  );

  /// The brand dashboard's "Page opens" figure (a `Text`).
  static const brandReachPageOpens = ValueKey<String>(
    'e2e-brand-reach-page-opens',
  );

  /// The brand dashboard's "Perk copies" figure (a `Text`).
  static const brandReachPerkCopies = ValueKey<String>(
    'e2e-brand-reach-perk-copies',
  );

  /// The brand dashboard's "Impressions" figure (a `Text`).
  static const brandReachImpressions = ValueKey<String>(
    'e2e-brand-reach-impressions',
  );

  /// The brand dashboard's "CTR to brand" figure (a `Text`).
  static const brandReachClickThroughRate = ValueKey<String>(
    'e2e-brand-reach-click-through-rate',
  );

  /// "Add member" on a brand page's team card, shown to an Owner only.
  static const brandTeamAdd = ValueKey<String>('e2e-brand-team-add');

  /// The nickname field of the add-member dialog.
  static const brandMemberAddNickname = ValueKey<String>(
    'e2e-brand-member-add-nickname',
  );

  /// The role picker of the add-member dialog.
  static const brandMemberAddRole = ValueKey<String>(
    'e2e-brand-member-add-role',
  );

  /// "Add" in the add-member dialog.
  static const brandMemberAddSubmit = ValueKey<String>(
    'e2e-brand-member-add-submit',
  );

  /// One suggestion under the add-member dialog's nickname field.
  static ValueKey<String> brandMemberSuggestion(String nickname) =>
      ValueKey<String>('e2e-brand-member-suggestion:$nickname');

  /// The menu button on a member's row, which opens role, billing and remove.
  static ValueKey<String> brandMemberMenu(String nickname) =>
      ValueKey<String>('e2e-brand-member-menu:$nickname');

  /// "Make billing" in a member's menu; absent on the billing member.
  static const brandMemberMakeBilling = ValueKey<String>(
    'e2e-brand-member-make-billing',
  );

  /// "Remove" in a member's menu.
  static const brandMemberRemove = ValueKey<String>('e2e-brand-member-remove');

  /// "Remove" in the confirmation that follows.
  static const brandMemberRemoveConfirm = ValueKey<String>(
    'e2e-brand-member-remove-confirm',
  );

  /// One role in a member menu's "Change role" submenu; [role] is the lower
  /// case name (`owner`, `manager`, `finance`, `analyst`).
  static ValueKey<String> brandMemberRole(String role) =>
      ValueKey<String>('e2e-brand-member-role:$role');

  /// A member's row in the team card.
  static ValueKey<String> brandMemberRow(String nickname) =>
      ValueKey<String>('e2e-brand-member-row:$nickname');

  /// The lockout page — what a locked account sees in place of the app.
  static const lockout = ValueKey<String>('e2e-lockout');

  /// "Replay →" on the lockout's row for the case's game: opens the game on
  /// the case's round.
  static const lockoutReplay = ValueKey<String>('e2e-lockout-replay');

  /// "Withdraw $X →" on the lockout's money card: the withdrawal form, as a
  /// dialog over the lockout.
  static const lockoutWithdraw = ValueKey<String>('e2e-lockout-withdraw');

  /// "Wallet history →" on a frozen account's lockout (EG-782): the wallet
  /// history, as a dialog over the lockout.
  static const lockoutHistory = ValueKey<String>('e2e-lockout-history');

  /// The e-mail button on a banned account's lockout (EG-782): a ban closes
  /// the wallet, and writing to the platform is what is left.
  static const lockoutContact = ValueKey<String>('e2e-lockout-contact');

  /// The lockout's way into the appeal: "Submit an appeal →", or "Appeal
  /// status →" once one is filed. Both open `/appeal`.
  static const appealEntry = ValueKey<String>('e2e-appeal-entry');

  /// The appeal form's statement field.
  static const appealStatement = ValueKey<String>('e2e-appeal-statement');

  /// The appeal form's "this is true, and the one appeal" tick — the whole
  /// row is the tap target.
  static const appealConfirm = ValueKey<String>('e2e-appeal-confirm');

  /// The appeal form's send button, enabled once the statement is long
  /// enough and the tick is set.
  static const appealSubmit = ValueKey<String>('e2e-appeal-submit');

  /// The appeal form's "add files" control, which opens the file dialog for
  /// evidence (EG-783).
  static const appealAttachFiles = ValueKey<String>('e2e-appeal-attach-files');

  /// "Back to the lobby →" under an upheld appeal: re-reads the session, so
  /// the lifted lock is gone here too, then opens the lobby.
  static const appealBackToLobby = ValueKey<String>('e2e-appeal-back-to-lobby');

  /// "in the public archive →" on the fair-play card under a refunded game in
  /// the player's own history: opens their Tribunal tab.
  static const fairPlayRefundArchive = ValueKey<String>(
    'e2e-fair-play-refund-archive',
  );

  /// The explainer video's poster on `/fair-play` (EG-887): a tap plays it in
  /// place on the web and opens the watch page elsewhere.
  static const fairPlayVideoPoster = ValueKey<String>(
    'e2e-fair-play-video-poster',
  );

  /// The player the poster turns into on the web once tapped.
  static const fairPlayVideoPlayer = ValueKey<String>(
    'e2e-fair-play-video-player',
  );

  /// "Review case" on one open Tribunal case, by its id: the control that
  /// opens the vote box (EG-670).
  static ValueKey<String> tribunalReview(int caseId) =>
      ValueKey<String>('e2e-tribunal-review-$caseId');

  /// The replay link on the game row of an expanded archive verdict — the
  /// lockout screen's own link keeps [lockoutReplay] (EG-671).
  static const archiveReplay = ValueKey<String>('e2e-archive-replay');

  /// The withdrawal form's destination-address field.
  static const withdrawAddress = ValueKey<String>('e2e-withdraw-address');

  /// The withdrawal form's amount field.
  static const withdrawAmount = ValueKey<String>('e2e-withdraw-amount');

  /// "Paste" on the withdrawal form's address field: fills it from the
  /// clipboard.
  static const withdrawPaste = ValueKey<String>('e2e-withdraw-paste');

  /// The withdrawal form's primary button. It reads "Continue", or "Verify
  /// identity to continue" once the amount passes the no-KYC allowance; the
  /// key stays on it either way.
  static const withdrawContinue = ValueKey<String>('e2e-withdraw-continue');

  /// The confirm step's submit button, which files the withdrawal ("Withdraw
  /// $X").
  static const withdrawConfirm = ValueKey<String>('e2e-withdraw-confirm');

  /// The withdrawal dialog's identity-check screen, drawn in place of the form
  /// (EG-843), by [gate] — `required`, `inReview` or `rejected`, the
  /// `WithdrawalKycGate` name.
  static ValueKey<String> withdrawKycGate(String gate) =>
      ValueKey<String>('e2e-withdraw-kyc-gate:$gate');

  /// "Verify identity" on that screen, opening the check.
  static const withdrawKycVerify = ValueKey<String>('e2e-withdraw-kyc-verify');

  /// "Contact support" on that screen after a rejected check.
  static const withdrawKycSupport = ValueKey<String>(
    'e2e-withdraw-kyc-support',
  );

  /// The way back to the check's own page after a rejected check.
  static const withdrawKycRetake = ValueKey<String>('e2e-withdraw-kyc-retake');

  /// The deposit step's "Verify now" link beside the one-time ID check line
  /// (EG-845).
  static const depositKycVerify = ValueKey<String>('e2e-deposit-kyc-verify');

  /// "Withdraw $X without it" under the form's primary button: fills the amount
  /// with what is left of the no-KYC allowance.
  static const withdrawWithoutVerification = ValueKey<String>(
    'e2e-withdraw-without-verification',
  );

  /// The withdrawal form's row for [network] (`eth` or `trx`, the wallet
  /// network's enum name).
  static ValueKey<String> withdrawNetwork(String network) =>
      ValueKey<String>('e2e-withdraw-network:$network');

  /// The wallet history modal's card (`/wallet/history`, EG-768).
  static const walletHistoryDialog = ValueKey<String>(
    'e2e-wallet-history-dialog',
  );

  /// The Wallet tab's no-KYC withdrawal limit row, and its Verify identity
  /// link (EG-768).
  static const walletNoKycLimit = ValueKey<String>('e2e-wallet-no-kyc-limit');
  static const walletNoKycVerify = ValueKey<String>('e2e-wallet-no-kyc-verify');

  /// The test-money site's ribbon above every page (EG-852), shown only where
  /// `GET /crypto/network` answers TESTNET.
  static const testMoneyRibbon = ValueKey<String>('e2e-test-money-ribbon');

  /// One withdrawal's row in the wallet's money history — the Wallet tab's and
  /// the history modal's — by its id.
  static ValueKey<String> walletHistoryWithdrawal(int id) =>
      ValueKey<String>('e2e-wallet-history-withdrawal:$id');

  /// The withdrawal screen's status chip ("In progress", "Cancelled", ...).
  static const withdrawStatusChip = ValueKey<String>(
    'e2e-withdraw-status-chip',
  );

  /// "Cancel withdrawal" on the withdrawal screen, shown while the server says
  /// the request can still be called back.
  static const withdrawCancel = ValueKey<String>('e2e-withdraw-cancel');

  /// "Talk to a human" on the withdrawal screen of a request under review.
  static const withdrawTalkToHuman = ValueKey<String>(
    'e2e-withdraw-talk-to-human',
  );

  /// "View history" on the withdrawal screen.
  static const withdrawViewHistory = ValueKey<String>(
    'e2e-withdraw-view-history',
  );

  /// "Close" on the withdrawal screen; there is always one.
  static const withdrawStatusClose = ValueKey<String>(
    'e2e-withdraw-status-close',
  );

  /// "Verify identity" on the screen of a request waiting for verification.
  static const withdrawVerify = ValueKey<String>('e2e-withdraw-verify');

  /// The upload control of one KYC photograph ([kind] is `idDocument` or
  /// `selfie`). Absent on a photograph that is accepted and fixed.
  static ValueKey<String> kycUpload(String kind) =>
      ValueKey<String>('e2e-kyc-upload:$kind');

  /// "Submit for review" on the verification page.
  static const kycSubmit = ValueKey<String>('e2e-kyc-submit');

  /// "Continue withdrawal" on an approved verification.
  static const kycContinueWithdrawal = ValueKey<String>(
    'e2e-kyc-continue-withdrawal',
  );

  /// The "In review · ≈ N h" badge of a submission under review.
  static const kycStatusBadge = ValueKey<String>('e2e-kyc-status-badge');

  /// "Talk to support" on a rejected verification.
  static const kycTalkToSupport = ValueKey<String>('e2e-kyc-talk-to-support');

  /// One photograph's row (name, upload time, status) on the verification page.
  static ValueKey<String> kycDocumentRow(String kind) =>
      ValueKey<String>('e2e-kyc-document-row:$kind');

  /// One mission on the player's card ([missionId]); whatever state it is in.
  static ValueKey<String> missionRow(int missionId) =>
      ValueKey<String>('e2e-mission-row:$missionId');

  /// The progress bar of one mission's row.
  static ValueKey<String> missionProgress(int missionId) =>
      ValueKey<String>('e2e-mission-progress:$missionId');

  /// "Claim" on one mission's row. Present only while the reward is
  /// collectable.
  static ValueKey<String> missionClaim(int missionId) =>
      ValueKey<String>('e2e-mission-claim:$missionId');

  /// The "✓ paid" mark of one mission's row, once the reward is collected.
  static ValueKey<String> missionPaid(int missionId) =>
      ValueKey<String>('e2e-mission-paid:$missionId');

  /// The mission catalog block on /sponsors.
  static const sponsorCatalog = ValueKey<String>('e2e-sponsor-catalog');

  /// One group of the catalog ([category]: PRESENCE, AUDIENCE, SKILL, BRAND or
  /// ADVOCACY).
  static ValueKey<String> sponsorCatalogGroup(String category) =>
      ValueKey<String>('e2e-sponsor-catalog-group:$category');

  /// The "Never in the catalog" list, on /sponsors and in the add-mission
  /// dialog.
  static const sponsorBanList = ValueKey<String>('e2e-sponsor-ban-list');

  /// The escrow meter at the top of the player's missions card.
  static const missionFundMeter = ValueKey<String>('e2e-mission-fund-meter');

  /// The signed-in account button in the app bar. The nickname beside the
  /// avatar is hidden whenever the bar holds the main menu inline, so a test
  /// cannot find the button by the name (EG-717).
  static const userAccountButton = ValueKey<String>('e2e-user-account-button');

  /// "Sponsor review" in the account menu — drawn for administrators only.
  static const userMenuSponsorReview = ValueKey<String>(
    'e2e-user-menu-sponsor-review',
  );

  /// The admin menu's way to the test-money page (EG-709).
  static const userMenuTestMoney = ValueKey<String>('e2e-user-menu-test-money');

  /// The account menu's way to the support chat, on every page (EG-788).
  static const userMenuSupport = ValueKey<String>('e2e-user-menu-support');

  /// The account menu's way to the language picker, naming the language the
  /// site is in (EG-804).
  static const userMenuLanguage = ValueKey<String>('e2e-user-menu-language');

  /// The landing's public nav language control, a guest's way to the picker
  /// (EG-816).
  static const landingLanguage = ValueKey<String>('e2e-landing-language');

  /// The app shell's language control beside "Sign in", a signed-out
  /// visitor's way to the picker on every page inside the shell (EG-826).
  static const shellLanguage = ValueKey<String>('e2e-shell-language');

  /// The drawer's `Language · <current>` row, for a signed-out visitor
  /// (EG-826).
  static const drawerLanguage = ValueKey<String>('e2e-drawer-language');

  /// The drawer's close button, level with its wordmark (EG-838).
  static const drawerClose = ValueKey<String>('e2e-drawer-close');

  /// Settings → Game's language control, which opens the picker (EG-804).
  static const settingsLanguage = ValueKey<String>('e2e-settings-language');

  /// One language in the picker, by its code (`ar`) — the label is the
  /// language's own name, which a test should not have to spell (EG-804).
  static ValueKey<String> languageOption(String code) =>
      ValueKey<String>('e2e-language-option:$code');

  /// The account menu's Wallet row, opening the profile's Wallet tab (EG-813).
  /// It took the place of the Add funds, Withdraw and History rows (EG-768):
  /// a flow that opened one of those modals from the menu now opens the tab
  /// and takes the action from its balance card, or from the header pill's +.
  static const userMenuWallet = ValueKey<String>('e2e-user-menu-wallet');

  /// The header balance pill's two targets (EG-813): the amount, opening the
  /// Wallet tab, and the "+" (not drawn on a phone), opening the popover.
  static const balancePillAmount = ValueKey<String>('e2e-balance-pill-amount');
  static const balancePillAdd = ValueKey<String>('e2e-balance-pill-add');

  /// The test-money page's nickname, amount and submit (EG-709).
  static const adminTestMoneyNickname = ValueKey<String>(
    'e2e-admin-test-money-nickname',
  );
  static const adminTestMoneyAmount = ValueKey<String>(
    'e2e-admin-test-money-amount',
  );
  static const adminTestMoneyCredit = ValueKey<String>(
    'e2e-admin-test-money-credit',
  );

  /// "Verify" on one brand waiting for review ([slug]).
  static ValueKey<String> adminSponsorsBrandVerify(String slug) =>
      ValueKey<String>('e2e-admin-sponsors-brand-verify:$slug');

  /// "Reject" on one brand waiting for review ([slug]); opens the reason
  /// dialog.
  static ValueKey<String> adminSponsorsBrandReject(String slug) =>
      ValueKey<String>('e2e-admin-sponsors-brand-reject:$slug');

  /// "Approve" on one quiz waiting for review ([missionId]).
  static ValueKey<String> adminSponsorsQuizApprove(int missionId) =>
      ValueKey<String>('e2e-admin-sponsors-quiz-approve:$missionId');

  /// "Reject" on one quiz waiting for review ([missionId]); opens the note
  /// dialog.
  static ValueKey<String> adminSponsorsQuizReject(int missionId) =>
      ValueKey<String>('e2e-admin-sponsors-quiz-reject:$missionId');

  /// "Nothing waiting." under the brands section.
  static const adminSponsorsEmptyBrands = ValueKey<String>(
    'e2e-admin-sponsors-empty-brands',
  );

  /// "Nothing waiting." under the quizzes section.
  static const adminSponsorsEmptyQuizzes = ValueKey<String>(
    'e2e-admin-sponsors-empty-quizzes',
  );

  /// The text field of the review dialogs — the reason for a brand, the note
  /// for a quiz.
  static const adminSponsorsRejectText = ValueKey<String>(
    'e2e-admin-sponsors-reject-text',
  );

  /// The "Reject" button inside the review dialogs.
  static const adminSponsorsRejectConfirm = ValueKey<String>(
    'e2e-admin-sponsors-reject-confirm',
  );

  /// The quiz-status chip on one mission row of a campaign ([missionId]).
  static ValueKey<String> missionQuizStatus(int missionId) =>
      ValueKey<String>('e2e-mission-quiz-status:$missionId');

  /// The statement card on a brand's cabinet.
  static const brandStatement = ValueKey<String>('e2e-brand-statement');

  /// One row of the statement, numbered from 0, newest first.
  static ValueKey<String> brandStatementRow(int index) =>
      ValueKey<String>('e2e-brand-statement-row:$index');

  /// The campaign filter of the statement ("All campaigns" and one entry per
  /// campaign).
  static const brandStatementFilter = ValueKey<String>(
    'e2e-brand-statement-filter',
  );

  /// "Download CSV" on the statement card.
  static const brandStatementCsv = ValueKey<String>('e2e-brand-statement-csv');

  /// "Load more" under the statement rows. Absent once the last page is in.
  static const brandStatementMore = ValueKey<String>(
    'e2e-brand-statement-more',
  );

  /// "Start now" on one package tier ([id]: `event` or `series`) on /sponsors.
  static ValueKey<String> packageStart(String id) =>
      ValueKey<String>('e2e-package-start:$id');

  /// The package chip at the top of the new-campaign dialog.
  static const campaignPackageChip = ValueKey<String>(
    'e2e-campaign-package-chip',
  );

  /// The package and term lines in the campaign page's header.
  static const campaignTerm = ValueKey<String>('e2e-campaign-term');

  /// The "Youth event" switch on the create wizard's rules step.
  static const wizardYouthSwitch = ValueKey<String>('e2e-wizard-youth-switch');

  /// The sentence under the create wizard's footer when the server refused the
  /// tournament for a reason it named.
  static const wizardRefusal = ValueKey<String>('e2e-wizard-refusal');

  /// The Casual / Rated / Youth chip on one tournament ([tournamentId]): its
  /// row in a brand's events, and the tournament page's header.
  static ValueKey<String> eventClassChip(String tournamentId) =>
      ValueKey<String>('e2e-event-class-chip:$tournamentId');

  /// "Add events" on the campaign page's events block.
  static const campaignAddEvents = ValueKey<String>('e2e-campaign-add-events');

  /// One row in the add-events dialog ([tournamentId]).
  static ValueKey<String> availableEventRow(String tournamentId) =>
      ValueKey<String>('e2e-available-event-row:$tournamentId');

  /// "Add {n} events" at the foot of the add-events dialog.
  static const availableEventsSubmit = ValueKey<String>(
    'e2e-available-events-submit',
  );

  /// "+ New event" on the campaign page's events block.
  static const campaignNewEvent = ValueKey<String>('e2e-campaign-new-event');

  /// "Remove from campaign" on one event ([tournamentId]) of a draft campaign.
  static ValueKey<String> campaignEventRemove(String tournamentId) =>
      ValueKey<String>('e2e-campaign-event-remove:$tournamentId');

  /// The "Let {brand} name you" card on a settled sponsored tournament's rail.
  static const mediaConsentCard = ValueKey<String>('e2e-media-consent-card');

  /// "Allow" on one row of that card ([purpose] is the wire word, e.g.
  /// `WINNER_BADGE`). Disabled while the grant is in flight.
  static ValueKey<String> mediaConsentAllow(String purpose) =>
      ValueKey<String>('e2e-media-consent-allow:$purpose');

  /// "Withdraw" on one granted row of that card ([purpose], as above).
  static ValueKey<String> mediaConsentWithdraw(String purpose) =>
      ValueKey<String>('e2e-media-consent-withdraw:$purpose');

  /// The "Who you may name" block on the brand's cabinet.
  static const brandConsents = ValueKey<String>('e2e-brand-consents');

  /// The five-gate checks block on the campaign page.
  static const campaignChecks = ValueKey<String>('e2e-campaign-checks');

  /// One gate's row in that block ([gate] is 1..5).
  static ValueKey<String> campaignCheck(int gate) =>
      ValueKey<String>('e2e-campaign-check:$gate');

  // Promotions (EG-815).
  static const navPromotions = ValueKey<String>('e2e-nav-promotions');
  static const userMenuPromotions = ValueKey<String>(
    'e2e-user-menu-promotions',
  );
  static const userMenuPromotionsAdmin = ValueKey<String>(
    'e2e-user-menu-promotions-admin',
  );
  static ValueKey<String> promotionCard(int campaignId) =>
      ValueKey<String>('e2e-promotion-card-$campaignId');
  static const promotionsTeaser = ValueKey<String>('e2e-promotions-teaser');
  static const promotionStartAttempt = ValueKey<String>(
    'e2e-promotion-start-attempt',
  );
  static const promotionAdvance = ValueKey<String>('e2e-promotion-advance');
  static const promotionPlayAgain = ValueKey<String>(
    'e2e-promotion-play-again',
  );
  static const promotionSignIn = ValueKey<String>('e2e-promotion-sign-in');
  static const promotionPawn = ValueKey<String>('e2e-promotion-pawn');
  static const adminPromotionNew = ValueKey<String>('e2e-admin-promotion-new');
  static const adminPromotionSave = ValueKey<String>(
    'e2e-admin-promotion-save',
  );
  static ValueKey<String> adminPromotionActivate(int campaignId) =>
      ValueKey<String>('e2e-admin-promotion-activate-$campaignId');
  static ValueKey<String> adminPromotionClose(int campaignId) =>
      ValueKey<String>('e2e-admin-promotion-close-$campaignId');
  static ValueKey<String> adminPromotionEdit(int campaignId) =>
      ValueKey<String>('e2e-admin-promotion-edit-$campaignId');
  static ValueKey<String> adminPromotionStats(int campaignId) =>
      ValueKey<String>('e2e-admin-promotion-stats-$campaignId');
  static const walletBonuses = ValueKey<String>('e2e-wallet-bonuses');
  static const settingsShowInPromoWinners = ValueKey<String>(
    'e2e-settings-show-in-promo-winners',
  );

  // The admin roles page (EG-827).
  static const userMenuUserRoles = ValueKey<String>('e2e-user-menu-user-roles');
  static const adminUsersSearchField = ValueKey<String>(
    'e2e-admin-users-search-field',
  );
  static const adminUsersSearch = ValueKey<String>('e2e-admin-users-search');

  /// The grant or revoke button of [role] (`ADMIN`, `MODERATOR`) on
  /// [userId]'s card.
  static ValueKey<String> adminUsersRoleToggle(int userId, String role) =>
      ValueKey<String>('e2e-admin-users-role-toggle:$userId:$role');

  /// [userId]'s card in the search results.
  static ValueKey<String> adminUsersAccount(int userId) =>
      ValueKey<String>('e2e-admin-users-account:$userId');
  static const adminUsersConfirm = ValueKey<String>('e2e-admin-users-confirm');
  static const adminUsersHistory = ValueKey<String>('e2e-admin-users-history');

  // The identity review queue (EG-844).
  static const userMenuKycReview = ValueKey<String>('e2e-user-menu-kyc-review');

  /// The queue's tab for a status (`PENDING`, `DUPLICATE_SUSPECTED`).
  static ValueKey<String> adminKycTab(String status) =>
      ValueKey<String>('e2e-admin-kyc-tab:$status');

  /// Submission [id]'s card, and its two decisions.
  static ValueKey<String> adminKycCard(int id) =>
      ValueKey<String>('e2e-admin-kyc-card:$id');
  static ValueKey<String> adminKycApprove(int id) =>
      ValueKey<String>('e2e-admin-kyc-approve:$id');
  static ValueKey<String> adminKycReject(int id) =>
      ValueKey<String>('e2e-admin-kyc-reject:$id');

  /// The outcome of the last decision, above the queue.
  static const adminKycNotice = ValueKey<String>('e2e-admin-kyc-notice');

  // The approve form.
  static const adminKycCountry = ValueKey<String>('e2e-admin-kyc-country');

  /// The document type option [type] (`PASSPORT`, `ID_CARD`, …).
  static ValueKey<String> adminKycDocumentType(String type) =>
      ValueKey<String>('e2e-admin-kyc-document-type:$type');
  static const adminKycDocumentNumber = ValueKey<String>(
    'e2e-admin-kyc-document-number',
  );
  static const adminKycApproveConfirm = ValueKey<String>(
    'e2e-admin-kyc-approve-confirm',
  );
  static const adminKycFormError = ValueKey<String>('e2e-admin-kyc-form-error');

  // The reject form.
  static const adminKycRejectNote = ValueKey<String>(
    'e2e-admin-kyc-reject-note',
  );
  static const adminKycRejectConfirm = ValueKey<String>(
    'e2e-admin-kyc-reject-confirm',
  );

  // The Kickstarter creator program (EG-875).
  static const creatorNickname = ValueKey<String>('e2e-creator-nickname');
  static const creatorEmail = ValueKey<String>('e2e-creator-email');
  static const creatorHoneypot = ValueKey<String>('e2e-creator-honeypot');
  static const creatorAgreeTerms = ValueKey<String>('e2e-creator-agree-terms');
  static const creatorAgreeData = ValueKey<String>('e2e-creator-agree-data');
  static const creatorAgreeDisclosure = ValueKey<String>(
    'e2e-creator-agree-disclosure',
  );
  static const creatorSubmit = ValueKey<String>('e2e-creator-submit');
  static const creatorSent = ValueKey<String>('e2e-creator-sent');
  static const creatorDashboard = ValueKey<String>('e2e-creator-dashboard');
  static const creatorAddPublication = ValueKey<String>(
    'e2e-creator-add-publication',
  );
  static const adminKickstarter = ValueKey<String>('e2e-admin-kickstarter');
  static const adminKickstarterApprove = ValueKey<String>(
    'e2e-admin-kickstarter-approve',
  );
  static const userMenuKickstarterAdmin = ValueKey<String>(
    'e2e-user-menu-kickstarter-admin',
  );

  // The Kickstarter landing (EG-876).
  static const kickstarterLanding = ValueKey<String>('e2e-kickstarter-landing');
  static const kickstarterBadge = ValueKey<String>('e2e-kickstarter-badge');
  static const kickstarterMainAction = ValueKey<String>(
    'e2e-kickstarter-main-action',
  );
  static const kickstarterNotifyEmail = ValueKey<String>(
    'e2e-kickstarter-notify-email',
  );
  static const kickstarterNotifySubmit = ValueKey<String>(
    'e2e-kickstarter-notify-submit',
  );
  static const kickstarterNotifySent = ValueKey<String>(
    'e2e-kickstarter-notify-sent',
  );
  static const kickstarterProgress = ValueKey<String>(
    'e2e-kickstarter-progress',
  );
  static const kickstarterPoll = ValueKey<String>('e2e-kickstarter-poll');
  static const kickstarterShare = ValueKey<String>('e2e-kickstarter-share');

  // Kickstarter backers (EG-877).
  static const kickstarterBackerCard = ValueKey<String>(
    'e2e-kickstarter-backer-card',
  );
  static const kickstarterBackerEmail = ValueKey<String>(
    'e2e-kickstarter-backer-email',
  );
  static const kickstarterBackerCode = ValueKey<String>(
    'e2e-kickstarter-backer-code',
  );
  static const kickstarterBackerSend = ValueKey<String>(
    'e2e-kickstarter-backer-send',
  );
  static const kickstarterBackerConfirm = ValueKey<String>(
    'e2e-kickstarter-backer-confirm',
  );
  static const kickstarterBackerShowOnWall = ValueKey<String>(
    'e2e-kickstarter-backer-show-on-wall',
  );
  static const kickstarterBackersWall = ValueKey<String>(
    'e2e-kickstarter-backers-wall',
  );
  static const kickstarterBackersEmpty = ValueKey<String>(
    'e2e-kickstarter-backers-empty',
  );
  static const kickstarterBackersSection = ValueKey<String>(
    'e2e-kickstarter-backers-section',
  );
  static const adminUsersBackersFilter = ValueKey<String>(
    'e2e-admin-users-backers-filter',
  );

  // Playing the computer (EG-883).

  /// "Play the computer" on the no-opponent card of a free classic or
  /// antichess search; absent from any other.
  static const matchmakingPlayComputer = ValueKey<String>(
    'e2e-matchmaking-play-computer',
  );

  /// The level picker the button opens.
  static const botLevelDialog = ValueKey<String>('e2e-bot-level-dialog');

  /// One level in the picker, by `BotLevel.name` — `easy`, `medium`, `hard`.
  static ValueKey<String> botLevel(String level) =>
      ValueKey<String>('e2e-bot-level-$level');

  // The game type picker (EG-886).

  /// The closed "Game type" selector of the create-game form, the challenge
  /// dialog and the tournament wizard; a tap opens the picker.
  static const gameVariantSelect = ValueKey<String>('e2e-game-variant-select');

  /// The picker as a panel of cards, on a screen wider than a tablet.
  static const gameVariantPanel = ValueKey<String>('e2e-game-variant-panel');

  /// The picker as a bottom sheet, on a phone or a small tablet.
  static const gameVariantSheet = ValueKey<String>('e2e-game-variant-sheet');

  /// One variant in the picker, by `GameVariant.name` — `classic`,
  /// `chess960`, `antiChess`…
  static ValueKey<String> gameVariantOption(String variant) =>
      ValueKey<String>('e2e-game-variant-option:$variant');
}
