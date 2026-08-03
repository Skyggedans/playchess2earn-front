import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// How an arena works, in the player's words.
///
/// Ships on the lobby and on the tournament page alike: the scoring rule (a win
/// is 2, two in a row doubles everything after) is the single thing players
/// most often get wrong, and it decides money.
class ArenaFaqBlock extends StatelessWidget {
  const ArenaFaqBlock({super.key, this._isRated = true, this._isLive = true});

  final bool _isRated;
  final bool _isLive;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.faq;

    return SurfaceCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(t.title, style: AppText.h3),
          const SizedBox(height: 14),
          if (_isLive) ...[
            Text(t.notified, style: AppText.bodyDim.copyWith(height: 1.6)),
            const SizedBox(height: 14),
          ],
          _Entry(
            question: t.ratedQuestion,
            answer: _isRated ? t.ratedAnswer : t.casualAnswer,
          ),
          _Entry(question: t.scoreQuestion, answer: t.scoreAnswer),
          _Entry(question: t.winnerQuestion, answer: t.winnerAnswer),
          _Entry(question: t.pairingQuestion, answer: t.pairingAnswer),
          _Entry(question: t.endQuestion, answer: t.endAnswer, isLast: true),
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.question,
    required this.answer,
    this.isLast = false,
  });

  final String question;
  final String answer;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(question, style: AppText.bodyBold),
          const SizedBox(height: 5),
          Text(answer, style: AppText.bodyDim.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
