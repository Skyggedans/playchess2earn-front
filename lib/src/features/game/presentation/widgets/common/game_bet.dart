import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

class GameBet extends StatelessWidget {
  const GameBet({super.key, required this._bet});

  final Money _bet;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      children: [
        const Icon(Boxicons.bx_dollar_circle, size: 20),
        Text(formatMoneyNoTrailingZeroes(_bet)),
      ],
    );
  }
}
