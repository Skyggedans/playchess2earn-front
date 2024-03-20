import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameBet extends StatelessWidget {
  const GameBet({
    super.key,
    required this.bet,
  });

  final Money bet;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Boxicons.bx_dollar_circle,
          size: 20,
        ),
        const Spacer6(),
        Text(formatMoneyNoTrailingZeroes(bet)),
      ],
    );
  }
}
