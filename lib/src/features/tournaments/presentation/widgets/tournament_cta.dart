import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The single action a tournament page offers, and the note under it.
///
/// Six mutually exclusive branches, evaluated in this order — the order matters
/// because more than one can be true at once, and the most restrictive answer
/// is the honest one. A finished tournament is never joinable however eligible
/// you are; an ineligible player is told why rather than being offered a button
/// that will fail.
class TournamentCta extends StatelessWidget {
  const TournamentCta({
    super.key,
    required this._tournament,
    required this._eligibility,
    required this._isSignedIn,
    required this._isBusy,
    required this._onJoin,
    required this._onLeave,
    required this._onSignIn,
    required this._onResults,
  });

  final Tournament _tournament;
  final TournamentEligibility? _eligibility;
  final bool _isSignedIn;
  final bool _isBusy;
  final VoidCallback _onJoin;
  final VoidCallback _onLeave;
  final VoidCallback _onSignIn;
  final VoidCallback _onResults;

  @override
  Widget build(BuildContext context) {
    final (button, note) = _resolve(context);

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        button,
        if (note != null) ...[
          const SizedBox(height: 8),
          Text(note, style: AppText.captionFaint),
        ],
      ],
    );
  }

  (Widget, String?) _resolve(BuildContext context) {
    final t = context.t.tournaments.cta;
    final fee = _tournament.prize.entryFee;
    final feeLabel = fee > 0 ? ' ${formatMoney(fee)}' : '';

    if (_tournament.status == .canceled) {
      return (_Disabled(label: t.canceled), null);
    }

    if (_tournament.status == .completed) {
      return (
        GhostButton(onPressed: _onResults, child: Text(t.viewResults)),
        null,
      );
    }

    if (!_isSignedIn) {
      return (GoldButton(onPressed: _onSignIn, child: Text(t.signIn)), null);
    }

    if (_tournament.isJoined) {
      return (
        GhostButton(
          key: E2eKeys.tournamentLeave,
          onPressed: _isBusy ? null : _onLeave,
          child: Text(t.leave),
        ),
        _tournament.status == .scheduled ? t.noteFreeToLeave : t.noteJoined,
      );
    }

    final eligibility = _eligibility;

    if (eligibility != null && !eligibility.isEligible) {
      return (_Disabled(label: t.notEligible), t.noteEligibility);
    }

    if (_tournament.isFull) {
      return (_Disabled(label: t.full), null);
    }

    if (_tournament.status.isLive && !_tournament.isLateJoinOpen) {
      return (_Disabled(label: t.joiningClosed), t.noteLateClosed);
    }

    if (_tournament.status.isLive) {
      return (
        GoldButton(
          key: E2eKeys.tournamentJoin,
          onPressed: _isBusy ? null : _onJoin,
          child: Text(fee > 0 ? '${t.joinNow}$feeLabel' : t.joinLate),
        ),
        t.noteLateOpen,
      );
    }

    return (
      GoldButton(
        key: E2eKeys.tournamentJoin,
        onPressed: _isBusy ? null : _onJoin,
        child: Text(fee > 0 ? '${t.joinWithFee}$feeLabel' : t.join),
      ),
      t.noteFreeToLeave,
    );
  }
}

class _Disabled extends StatelessWidget {
  const _Disabled({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.5,
      child: GoldButton(onPressed: null, child: Text(label)),
    );
  }
}
