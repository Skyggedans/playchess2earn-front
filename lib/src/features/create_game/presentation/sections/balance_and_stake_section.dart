import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// Wallet balance beside the stake input and its quick-amount presets. Reads the
/// stake from the draft's `bet` and writes it back via [onGameUpdated].
class BalanceAndStakeSection extends HookWidget {
  const BalanceAndStakeSection({
    super.key,
    required this.game,
    required this.onGameUpdated,
    required this.balance,
    required this.onAddFunds,
  });

  final Game game;
  final void Function(Game) onGameUpdated;
  final double balance;
  final VoidCallback onAddFunds;

  @override
  Widget build(BuildContext context) {
    final amount = game.betAmount;
    final controller = useTextEditingController(text: '$amount');

    useEffect(() {
      if (controller.text != '$amount') {
        controller.text = '$amount';
      }

      return null;
    }, [amount]);

    void setAmount(int value) {
      final clamped = value < 0 ? 0 : value;

      onGameUpdated(
        game.copyWith(bet: Money.fromNum(clamped, isoCode: 'USDT')),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: const BoxDecoration(
                color: Palette.navy2,
                border: Border(right: BorderSide(color: Palette.line)),
              ),
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .start,
                children: [
                  Text(
                    context.t.home.cg.balance.toUpperCase(),
                    style: AppText.label,
                  ),
                  const SizedBox(height: 3),
                  CoinAmount(
                    amount: balance.toStringAsFixed(2),
                    size: 15,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  GestureDetector(
                    onTap: onAddFunds,
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 12,
                          color: Palette.yellow,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.t.lobby.balanceCard.addFunds,
                          style: AppText.captionStrong.copyWith(
                            fontSize: 11,
                            color: Palette.yellow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .center,
                  children: [
                    Text(
                      context.t.home.cg.yourStake.toUpperCase(),
                      style: AppText.label,
                    ),
                    const SizedBox(height: 8),
                    _StakeInput(controller: controller, onChanged: setAmount),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final b in [5, 10, 25]) ...[
                          if (b != 5) const SizedBox(width: 6),
                          Expanded(
                            child: _StakePreset(
                              value: b,
                              selected: amount == b,
                              onTap: () => setAmount(b),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StakeInput extends StatelessWidget {
  const _StakeInput({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final void Function(int) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        children: [
          Coin(size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) => onChanged(int.tryParse(v) ?? 0),
              style: AppText.captionStrong.copyWith(fontSize: 20),
              cursorColor: Palette.yellow,
              decoration: const InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StakePreset extends StatelessWidget {
  const _StakePreset({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Palette.yellowFill16 : Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.all(
            color: selected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          '$value',
          style: AppText.captionStrong.copyWith(
            fontSize: 12,
            color: selected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
