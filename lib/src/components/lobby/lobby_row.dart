import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class LobbyRow extends HookWidget {
  const LobbyRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Placeholder();
  }
}

class _Awaiting extends StatelessWidget {
  const _Awaiting({
    // ignore: unused_element
    super.key,
    required this.time,
  });

  final Duration time;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Boxicons.bx_time),
        const Spacer6(),
        Text(formatDurationInHhMm(time)),
      ],
    );
  }
}

class _Reputation extends StatelessWidget {
  const _Reputation({
    // ignore: unused_element
    super.key,
    required this.reputation,
  });

  final int reputation;

  @override
  Widget build(BuildContext context) {
    final color = switch (reputation) {
      >= 0 && <= 1 => context.colorScheme.error,
      >= 2 && <= 5 => context.appColors.warningColor,
      >= 6 && <= 8 => Colors.white,
      _ => context.appColors.okColor,
    };

    return Container(
      decoration: ShapeDecoration(
        color: Colors.white.withAlpha(30),
        shape: const StadiumBorder(),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
      ),
      child: Text(
        '$reputation/10',
        style: context.bodyMediumTextStyle!.copyWith(
          color: color,
        ),
      ),
    );
  }
}

class _TypeAndTime extends StatelessWidget {
  const _TypeAndTime({
    // ignore: unused_element
    super.key,
    required this.gameVariant,
    required this.gameTime,
  });

  final GameVariant gameVariant;
  final GameTimeLimit gameTime;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GameVariantIcon(
          gameVariant: gameVariant,
        ),
        const Spacer6(),
        GameTimeLimitIcon(
          gameTime: gameTime,
        ),
      ],
    );
  }
}
