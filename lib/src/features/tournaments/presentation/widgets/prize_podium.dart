import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The top three places, arranged 2–1–3 with the winner raised.
///
/// The wizard's last screen before money moves, so the shape carries the
/// meaning: a flat list of three numbers reads as a table, and this reads as a
/// podium. Places beyond the third are left to the ladder — a podium with six
/// steps is not a podium.
class PrizePodium extends StatelessWidget {
  const PrizePodium({super.key, required this._prizes});

  /// Amounts by place, best first. Shorter than three is drawn as it is.
  final List<double> _prizes;

  static const _heights = [64.0, 44.0, 34.0];

  @override
  Widget build(BuildContext context) {
    if (_prizes.isEmpty) return const SizedBox.shrink();

    // 2nd, 1st, 3rd — the order they stand in, not the order they finished.
    final order = [
      if (_prizes.length > 1) 2,
      1,
      if (_prizes.length > 2) 3,
    ];

    return Row(
      crossAxisAlignment: .end,
      children: [
        for (final place in order)
          Expanded(
            child: _Step(
              place: place,
              amount: _prizes[place - 1],
              height: _heights[place - 1],
            ),
          ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this._place,
    required this._amount,
    required this._height,
  });

  final int _place;
  final double _amount;
  final double _height;

  @override
  Widget build(BuildContext context) {
    final metal = switch (_place) {
      1 => Palette.medalGold,
      2 => Palette.medalSilver,
      _ => Palette.medalBronze,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: .min,
        children: [
          CoinAmount(amount: formatMoney(_amount), size: 13),
          const SizedBox(height: 6),
          Container(
            height: _height,
            alignment: .topCenter,
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: metal.withValues(alpha: .16),
              border: Border(top: BorderSide(color: metal, width: 2)),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
            child: Text(
              formatPlace(context, _place),
              style: AppText.captionStrong.copyWith(color: metal),
            ),
          ),
        ],
      ),
    );
  }
}
