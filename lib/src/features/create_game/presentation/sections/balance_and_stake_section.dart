import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';

/// Wallet balance beside the stake input and its quick-amount presets. Reads the
/// stake from the draft's `bet` and writes it back via [onGameUpdated].
class BalanceAndStakeSection extends HookWidget {
  const BalanceAndStakeSection({
    super.key,
    required this._game,
    required this._onGameUpdated,
    required this._balance,
    required this._onAddFunds,
    this._isFreePlayOnly = false,
    this._stakeCapUsd,
    this._stakeCapSetAt,
    this._isStakeCapPlatform = false,
    this._onReviewLimits,
  });

  final Game _game;
  final void Function(Game) _onGameUpdated;

  /// Null while the wallet has not answered: drawn as a dash, never as a zero.
  final double? _balance;
  final ValueChanged<double?> _onAddFunds;

  /// In a free-play region there is no stake to set and nothing to top up, so
  /// the editor and the "Add funds" link are replaced by a plain statement
  /// rather than left live and refused by the server.
  final bool _isFreePlayOnly;

  /// The per-game cap in force, or null when there is none — the LOWER of the
  /// player's own limit and any their reputation band imposes. Presets above it
  /// are drawn locked rather than hidden: the point of a cap is seeing it hold.
  final double? _stakeCapUsd;

  /// When the player set their own stake cap. Carried separately from
  /// [_stakeCapUsd], which is a derived figure that collapses the player's cap
  /// and the platform's into one number and so cannot carry a date.
  final DateTime? _stakeCapSetAt;

  /// Whether that cap is the platform's rather than the player's own. The two
  /// need different copy — one they can go and change, one they cannot.
  final bool _isStakeCapPlatform;

  final VoidCallback? _onReviewLimits;

  @override
  Widget build(BuildContext context) {
    final amount = _game.betAmount;
    final controller = useTextEditingController(text: '$amount');

    useEffect(() {
      if (controller.text != '$amount') {
        controller.text = '$amount';
      }

      return null;
    }, [amount]);

    void setAmount(int value) {
      final clamped = value < 0 ? 0 : value;

      _onGameUpdated(
        _game.copyWith(bet: Money.fromNum(clamped, isoCode: 'USDT')),
      );
    }

    final cap = _stakeCapUsd;
    final isOverCap = cap != null && amount > cap;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _body(context, controller, setAmount, amount, cap),
        if (isOverCap) ...[
          const SizedBox(height: 10),
          RgStakeCapNotice(
            capUsd: cap,
            setAt: _stakeCapSetAt,
            isPlatform: _isStakeCapPlatform,
            onUseCap: () => setAmount(cap.round()),
            onReviewLimits: _onReviewLimits ?? () {},
          ),
        ],
      ],
    );
  }

  Widget _body(
    BuildContext context,
    TextEditingController controller,
    void Function(int) setAmount,
    int amount,
    double? cap,
  ) {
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
                    amount: _balance?.toStringAsFixed(2) ?? '—',
                    size: 15,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (!_isFreePlayOnly)
                    GestureDetector(
                      // The balance card offers a top-up with no stake in mind,
                      // so there is no shortfall to name.
                      onTap: () => _onAddFunds(null),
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
                    if (_isFreePlayOnly)
                      const _FreePlayStake()
                    else ...[
                      _StakeInput(controller: controller, onChanged: setAmount),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final b in [0, 5, 10, 25]) ...[
                            if (b != 0) const SizedBox(width: 6),
                            Expanded(
                              child: _StakePreset(
                                value: b,
                                selected: amount == b,
                                isLocked: cap != null && b > cap,
                                capUsd: cap,
                                isCapPlatform: _isStakeCapPlatform,
                                onTap: () => setAmount(b),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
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
  const _StakeInput({required this._controller, required this._onChanged});

  final TextEditingController _controller;
  final void Function(int) _onChanged;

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
              controller: _controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) => _onChanged(int.tryParse(v) ?? 0),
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
    required this._value,
    required this._selected,
    required this._onTap,
    this._isLocked = false,
    this._capUsd,
    this._isCapPlatform = false,
  });

  final int _value;
  final bool _selected;
  final VoidCallback _onTap;
  final bool _isLocked;
  final double? _capUsd;

  /// Whether the cap is the platform's. "Above YOUR stake limit" is the wrong
  /// sentence for a ceiling the player never set.
  final bool _isCapPlatform;

  @override
  Widget build(BuildContext context) {
    if (_isLocked) {
      return Tooltip(
        message: _isCapPlatform
            ? context.t.responsible.createGame.aboveCapPlatform(
                cap: '\$${_capUsd!.round()}',
              )
            : context.t.responsible.createGame.aboveCap(
                cap: '\$${_capUsd!.round()}',
              ),
        child: Opacity(opacity: 0.45, child: _chip(context, isEnabled: false)),
      );
    }

    return _chip(context, isEnabled: true);
  }

  Widget _chip(BuildContext context, {required bool isEnabled}) {
    return GestureDetector(
      onTap: isEnabled ? _onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill16 : Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.all(
            color: _selected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          // Zero is said in a word: it is the free game, and a bare 0 beside
          // 5, 10 and 25 reads as a stake nobody would pick.
          _value == 0 ? context.t.home.cg.stakeFree : '$_value',
          maxLines: 1,
          overflow: .ellipsis,
          style: AppText.captionStrong.copyWith(
            fontSize: 12,
            color: _selected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}

/// What replaces the stake editor where money play is not offered.
class _FreePlayStake extends StatelessWidget {
  const _FreePlayStake();

  @override
  Widget build(BuildContext context) {
    final t = context.t.geo.free;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Pill(child: Text(t.stakeLabel)),
        const SizedBox(height: 6),
        Text(
          t.stakeNote,
          style: AppText.captionFaint.copyWith(fontSize: 11.5, height: 1.45),
        ),
      ],
    );
  }
}
