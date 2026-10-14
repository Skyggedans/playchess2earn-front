import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

/// Tribunal fixtures for the widget tests. The Tribunal tab always reads its
/// providers (no demo branch), so these exist only to override them. Ported
/// from `design/profile-data.jsx` (TRIBUNAL_OPEN / TRIBUNAL_RESOLVED).

/// Three open cases mirroring `design/profile-data.jsx` TRIBUNAL_OPEN.
List<TribunalCase> demoOpenCases() => [
  TribunalCase(
    id: 1521,
    type: .engineAssistance,
    title: 'Engine assistance',
    stake: 50,
    accusedMasked: 'k*****r99',
    evidence: '94% engine match across 4 games · avg move time 4.1 s flat',
    votesIn: 3,
    votesNeeded: 5,
    closesAt: DateTime.now().add(const Duration(hours: 14)),
    canReview: false,
    hasVoted: false,
  ),
  TribunalCase(
    id: 1524,
    type: .chatAbuse,
    title: 'Chat abuse',
    stake: 5,
    accusedMasked: 'd*****t12',
    evidence: 'Chat transcript attached · 2 prior warnings',
    votesIn: 1,
    votesNeeded: 5,
    closesAt: DateTime.now().add(const Duration(days: 2)),
    canReview: false,
    hasVoted: false,
  ),
  TribunalCase(
    id: 1526,
    type: .sandbagging,
    title: 'Sandbagging',
    stake: 10,
    accusedMasked: 'm*****o45',
    evidence:
        'Rating −410 in 30 games, then entered \$2 pool and won 18 straight',
    votesIn: 4,
    votesNeeded: 5,
    closesAt: DateTime.now().add(const Duration(hours: 6)),
    canReview: false,
    hasVoted: false,
  ),
];

/// Resolved cases with full public panels (TRIBUNAL_RESOLVED), the last one
/// a verdict a fresh panel overturned on appeal.
final List<TribunalResolvedCase> demoVerdictArchive = [
  TribunalResolvedCase(
    id: 1482,
    type: .chatAbuse,
    title: 'Chat abuse',
    accused: 'vasilisa_andrevna',
    resolvedAt: DateTime(2025, 10, 12),
    verdict: .guilty,
    penaltySummary: '−5 reputation · 7-day chat mute',
    agree: 5,
    total: 5,
    panel: [
      (
        nickname: 'silentrook88',
        accuracyPct: 96,
        vote: VoteChoice.guilty,
        rationale:
            'Transcript is unambiguous; second offense in 6 months. Standard −5 applies.',
      ),
      (
        nickname: 'queens_gambit_irl',
        accuracyPct: 93,
        vote: VoteChoice.guilty,
        rationale:
            'Clear violation of chat rules §3.2. No provocation in the log.',
      ),
      (
        nickname: 'mate_in_won',
        accuracyPct: 91,
        vote: VoteChoice.guilty,
        rationale: 'Matches prior warning pattern. Mute is proportionate.',
      ),
      // Neither verdict: a reviewer who stood aside is on the public record
      // too, and must not read as a vote either way.
      (
        nickname: 'endgame_owl',
        accuracyPct: 88,
        vote: VoteChoice.abstain,
        rationale: 'I played the accused in a club match last month.',
      ),
    ].map(_panelist).toList(),
  ),
  TribunalResolvedCase(
    id: 1455,
    type: .engineAssistance,
    title: 'Engine assistance',
    accused: 'h*****k77',
    resolvedAt: DateTime(2025, 11, 1),
    verdict: .notGuilty,
    penaltySummary: 'Case dismissed · reporter notified',
    agree: 5,
    total: 5,
    panel: [
      (
        nickname: 'kingslayer_x',
        accuracyPct: 97,
        vote: VoteChoice.notGuilty,
        rationale:
            'The whole game is Najdorf theory + a forced endgame. Accuracy alone proves nothing.',
      ),
      (
        nickname: 'frosted_bishop',
        accuracyPct: 89,
        vote: VoteChoice.notGuilty,
        rationale: 'Move times vary naturally; no flat-timing signature.',
      ),
    ].map(_panelist).toList(),
  ),
  TribunalResolvedCase(
    id: 1431,
    type: .winTrading,
    title: 'Win trading',
    accused: 'endgame_owl',
    resolvedAt: DateTime(2025, 9, 20),
    verdict: .guilty,
    penaltySummary: '−20 reputation',
    agree: 4,
    total: 5,
    panel: const [],
    overturnedAt: DateTime(2025, 9, 24),
    overturnedByCaseId: 1440,
  ),
];

TribunalPanelist _panelist(
  ({String nickname, int accuracyPct, VoteChoice vote, String rationale}) p,
) => TribunalPanelist(
  nickname: p.nickname,
  accuracyPct: p.accuracyPct,
  vote: p.vote,
  rationale: p.rationale,
);

/// The three earned axes met, and neither of the two steps taken yet — which
/// is what a candidate looking at the rail for the first time actually sees.
const TribunalEligibility _demoEligibility = TribunalEligibility(
  reputationHave: 92,
  reputationNeed: 90,
  gamesHave: 4101,
  gamesNeed: 500,
  accountAgeMonthsHave: 60,
  accountAgeMonthsNeed: 6,
  calibrationPassMark: 6,
  calibrationQuestions: 8,
  bondRequiredUsd: 20,
  meetsBaseline: true,
  meetsAll: false,
);

/// Everything done: calibration passed and the bond held.
const TribunalEligibility demoFullyEligible = TribunalEligibility(
  reputationHave: 92,
  reputationNeed: 90,
  gamesHave: 4101,
  gamesNeed: 500,
  accountAgeMonthsHave: 60,
  accountAgeMonthsNeed: 6,
  calibrationPassed: true,
  calibrationScore: 7,
  calibrationPassMark: 6,
  calibrationQuestions: 8,
  bondHeldUsd: 20,
  bondRequiredUsd: 20,
  meetsBaseline: true,
  meetsAll: true,
);

const ModeratorBond demoHeldBond = ModeratorBond(
  requiredUsd: 20,
  heldUsd: 20,
  state: .held,
  returnAccuracyPct: 70,
);

const ModeratorBond demoUnpostedBond = ModeratorBond(
  requiredUsd: 20,
  heldUsd: 0,
  returnAccuracyPct: 70,
);

/// An active moderator (status card with accuracy + reviewed count).
const TribunalModeratorStatus demoModeratorStatus = TribunalModeratorStatus(
  bond: demoHeldBond,
  isModerator: true,
  accuracyPct: 94,
  reviewedCount: 117,
  eligibility: _demoEligibility,
);

/// A candidate who has earned the three axes and taken neither of the two
/// steps — the state the rail opens in.
const TribunalModeratorStatus demoEligibleNonModerator =
    TribunalModeratorStatus(
      isModerator: false,
      eligibility: _demoEligibility,
      bond: demoUnpostedBond,
    );

/// A candidate with nothing left to do but press the button.
const TribunalModeratorStatus demoReadyNonModerator = TribunalModeratorStatus(
  isModerator: false,
  eligibility: demoFullyEligible,
  bond: demoHeldBond,
);
