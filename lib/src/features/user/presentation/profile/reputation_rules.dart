// The reference table under the Reputation tab: what moves a score, by how
// much, and who decides. Identical for every player — it is the published rule
// set, not anybody's data, which is why it survived the deletion of the demo
// file it used to share a home with.

/// One row in the "What moves the score" reference table. [kind] drives the
/// delta's colour; the rest is reference copy shared by every profile.
typedef RepRule = ({
  RepRuleKind kind,
  String label,
  String delta,
  String who,
  String note,
});

enum RepRuleKind { penalty, recovery }

const List<RepRule> repRules = [
  (
    kind: .penalty,
    label: 'Leaving a game / rage-quit',
    delta: '−3',
    who: 'Automatic',
    note:
        'Detected on disconnect without resignation; 5-min grace for '
        'connection loss.',
  ),
  (
    kind: .penalty,
    label: 'Clock stalling',
    delta: '−2',
    who: 'Automatic',
    note: 'Letting a lost clock run out repeatedly (3+ flagged games / week).',
  ),
  (
    kind: .penalty,
    label: 'Chat abuse / harassment',
    delta: '−5',
    who: 'Tribunal',
    note: 'Reported by opponent, confirmed by a 5-reviewer panel.',
  ),
  (
    kind: .penalty,
    label: 'Sandbagging',
    delta: '−15',
    who: 'Tribunal',
    note: 'Deliberately losing rated games to enter lower-stake pools.',
  ),
  (
    kind: .penalty,
    label: 'Win-trading / collusion',
    delta: '−25',
    who: 'Tribunal',
    note: 'Pre-arranged results between accounts; both sides penalized.',
  ),
  (
    kind: .penalty,
    label: 'Multi-accounting',
    delta: '−30',
    who: 'Staff + Tribunal',
    note:
        'Device & payment fingerprinting; all linked accounts share the '
        'penalty.',
  ),
  (
    kind: .penalty,
    label: 'Engine assistance',
    delta: '−40',
    who: 'Auto + Tribunal',
    note:
        'Engine-match analysis triggers a case; winnings frozen until '
        'verdict.',
  ),
  (
    kind: .recovery,
    label: 'Clean rated games',
    delta: '+1 / 10 games',
    who: 'Automatic',
    note: 'No reports, no disconnects. Caps at your band ceiling.',
  ),
  (
    kind: .recovery,
    label: 'Penalty decay',
    delta: 'expires',
    who: 'Automatic',
    note: 'Minor penalties (−5 and below) expire after 90 clean days.',
  ),
  (
    kind: .recovery,
    label: 'Successful appeal',
    delta: 'full refund',
    who: 'Tribunal',
    note: 'Overturned verdict restores score and unfreezes funds.',
  ),
];
