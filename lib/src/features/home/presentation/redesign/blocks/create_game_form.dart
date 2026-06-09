import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/atoms/home_atoms.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _modeKeys = [
  'classic',
  'crazy',
  'c960',
  'koth',
  'three',
  'atomic',
  'anti',
  'horde',
  'racing',
];

String _modeDesc(Translations l10n, String key) => switch (key) {
  'crazy' => l10n.home.modeDesc.crazy,
  'c960' => l10n.home.modeDesc.c960,
  'koth' => l10n.home.modeDesc.koth,
  'three' => l10n.home.modeDesc.three,
  'atomic' => l10n.home.modeDesc.atomic,
  'anti' => l10n.home.modeDesc.anti,
  'horde' => l10n.home.modeDesc.horde,
  'racing' => l10n.home.modeDesc.racing,
  _ => l10n.home.modeDesc.classic,
};

String _speedLabel(Translations l10n, String speed) => switch (speed) {
  'Bullet' => l10n.game.gameRating.bullet,
  'Blitz' => l10n.game.gameRating.blitz,
  'Rapid' => l10n.game.gameRating.rapid,
  _ => l10n.home.speed.classical,
};

GameVariant _variantOf(String mode) => switch (mode) {
  'crazy' => .crazyHouse,
  'c960' => .chess960,
  'koth' => .kingOfTheHill,
  'three' => .threeCheck,
  'atomic' => .atomic,
  'anti' => .antiChess,
  'horde' => .horde,
  'racing' => .racingKings,
  _ => .classic,
};

GameSideSelection _sideOf(String color) => switch (color) {
  'w' => .white,
  'b' => .black,
  _ => .random,
};

const _popular = <(int, int)>[
  (1, 0),
  (3, 2),
  (5, 0),
  (10, 0),
  (15, 10),
  (30, 0),
];

String _speedClass(int base, int inc) {
  final est = base * 60 + 40 * inc;

  if (est < 180) {
    return 'Bullet';
  }

  if (est < 480) {
    return 'Blitz';
  }

  if (est < 1500) {
    return 'Rapid';
  }

  return 'Classical';
}

Color _speedColor(String speed) => switch (speed) {
  'Bullet' => Palette.red,
  'Blitz' => Palette.yellow,
  'Rapid' => Palette.green,
  _ => Palette.blue,
};

/// `.cg` — "Create a game" form (Play for Money), redesigned per the bundle's
/// `home-form.jsx`. Submitting builds a [Game] and creates it through the
/// lobby controller, then navigates to the new game.
class CreateGameForm extends ConsumerStatefulWidget {
  const CreateGameForm({
    super.key,
    required this.balance,
    required this.onAddFunds,
  });

  final double balance;
  final VoidCallback onAddFunds;

  @override
  ConsumerState<CreateGameForm> createState() => _CreateGameFormState();
}

class _CreateGameFormState extends ConsumerState<CreateGameForm> {
  bool _creating = false;
  String _mode = 'classic';
  bool _modeOpen = false;
  int _amount = 10;
  bool _timed = true;
  int _base = 3;
  int _inc = 2;
  String _capture = 'full'; // off | full
  String _color = 'rand'; // w | rand | b
  int _ratingLow = 250; // how far below the player's rating (0..750)
  int _ratingHigh = 250; // how far above (0..750)
  late final TextEditingController _amountCtrl = TextEditingController(
    text: '$_amount',
  );

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _setAmount(int v) {
    final clamped = v < 0 ? 0 : v;
    setState(() => _amount = clamped);

    if (_amountCtrl.text != '$clamped') {
      _amountCtrl.text = '$clamped';
    }
  }

  Future<void> _submit() async {
    if (_creating) {
      return;
    }

    final game = Game.defaults().copyWith(
      type: .public,
      variant: _variantOf(_mode),
      side: _sideOf(_color),
      bet: Money.fromNumWithCurrency(_amount, Currency.create('USDT', 6)),
      timeLimit: _timed ? GameTimeLimit.limited : GameTimeLimit.unlimited,
      time: Duration(minutes: _base),
      timeIncrement: Duration(seconds: _inc),
      recordable: _capture == 'full',
      opponentRatingRangeMin: -_ratingLow,
      opponentRatingRangeMax: _ratingHigh,
    );

    setState(() => _creating = true);

    try {
      final created = await ref
          .read(lobbyControllerProvider.notifier)
          .createGame(game);

      if (mounted) {
        context.go('/${created.id}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _creating = false);

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.t.home.cg.createError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final insufficient = _amount > widget.balance;

    return SurfaceCard(
      clip: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          _head(),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                _balanceStake(),
                const SizedBox(height: 16),
                _modeAndSide(),
                const SizedBox(height: 16),
                _timeControl(),
                const SizedBox(height: 16),
                _fairPlay(),
                const SizedBox(height: 16),
                _ratingRange(),
                const SizedBox(height: 16),
                _footer(insufficient),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _head() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Text(
            context.t.home.cg.title,
            style: const TextStyle(
              fontFamily: kDisplayFontFamily,
              fontSize: 19,
              color: Palette.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.t.home.cg.smartDefaults,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Palette.inkFaint),
            ),
          ),
        ],
      ),
    );
  }

  // ---- balance + stake combined row ------------------------------------

  Widget _balanceStake() {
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
                    amount: widget.balance.toStringAsFixed(2),
                    size: 15,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  GestureDetector(
                    onTap: widget.onAddFunds,
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Icon(homeIcon('plus'), size: 12, color: Palette.yellow),
                        const SizedBox(width: 4),
                        Text(
                          context.t.lobby.balanceCard.addFunds,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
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
                    _stakeInput(),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final b in [5, 10, 25]) ...[
                          if (b != 5) const SizedBox(width: 6),
                          Expanded(child: _stakePreset(b)),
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

  Widget _stakeInput() {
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
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (v) => _setAmount(int.tryParse(v) ?? 0),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Palette.ink,
              ),
              cursorColor: Palette.yellow,
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stakePreset(int b) {
    final on = _amount == b;

    return GestureDetector(
      onTap: () => _setAmount(b),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? Palette.yellowFill16 : Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.all(color: on ? Palette.lineStrong : Palette.line),
        ),
        child: Text(
          '$b',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: on ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }

  // ---- mode + side -----------------------------------------------------

  Widget _modeAndSide() {
    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [_FieldLabel(context.t.home.cg.gameType), _modeSelect()],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: .start,
          children: [_FieldLabel(context.t.home.cg.side), _sidePicker()],
        ),
      ],
    );
  }

  Widget _modeSelect() {
    final l10n = context.t;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        GestureDetector(
          onTap: () => setState(() => _modeOpen = !_modeOpen),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _modeOpen ? Palette.navy1 : Palette.navy3,
              borderRadius: AppRadii.brMd,
              border: Border.all(
                color: _modeOpen ? Palette.lineStrong : Palette.line,
              ),
            ),
            child: Row(
              children: [
                GlyphBadge(
                  icon: homeIcon('board'),
                  boxSize: 34,
                  iconSize: 18,
                  radius: const BorderRadius.all(Radius.circular(9)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Text(
                        homeModeLabel(context, _mode),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Palette.ink,
                        ),
                      ),
                      Text(
                        _modeDesc(l10n, _mode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Palette.inkDim,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _modeOpen ? .5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    homeIcon('caret'),
                    size: 16,
                    color: Palette.yellow,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_modeOpen)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(maxHeight: 304),
            decoration: BoxDecoration(
              color: Palette.navy1,
              borderRadius: AppRadii.brMd,
              border: Border.all(color: Palette.lineStrong),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: .min,
                children: [for (final key in _modeKeys) _modeOption(key)],
              ),
            ),
          ),
      ],
    );
  }

  Widget _modeOption(String key) {
    final on = _mode == key;

    return GestureDetector(
      onTap: () => setState(() {
        _mode = key;
        _modeOpen = false;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: on ? Palette.yellowFill12 : null,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
        ),
        child: Row(
          children: [
            GlyphBadge(
              icon: homeIcon('board'),
              boxSize: 30,
              iconSize: 17,
              background: on ? Palette.yellowFill20 : Palette.navy3,
              radius: const BorderRadius.all(Radius.circular(8)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(
                    homeModeLabel(context, key),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Palette.ink,
                    ),
                  ),
                  Text(
                    _modeDesc(context.t, key),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Palette.inkDim,
                    ),
                  ),
                ],
              ),
            ),
            if (on) Icon(homeIcon('check'), size: 15, color: Palette.yellow),
          ],
        ),
      ),
    );
  }

  Widget _sidePicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          for (final s in ['w', 'rand', 'b']) ...[
            if (s != 'w') const SizedBox(width: 5),
            _sideDisc(s),
          ],
        ],
      ),
    );
  }

  Widget _sideDisc(String key) {
    final on = _color == key;

    return GestureDetector(
      onTap: () => setState(() => _color = key),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: on ? Palette.yellowFill14 : Palette.navy1,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(
            color: on ? Palette.yellow : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: key == 'rand'
                  ? const LinearGradient(
                      colors: [Color(0xFFF3ECDD), Color(0xFF14183A)],
                      stops: [.5, .5],
                    )
                  : null,
              color: key == 'w'
                  ? const Color(0xFFF3ECDD)
                  : key == 'b'
                  ? const Color(0xFF14183A)
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  // ---- time control ----------------------------------------------------

  Widget _timeControl() {
    final speed = _speedClass(_base, _inc);

    return Column(
      crossAxisAlignment: .start,
      children: [
        _FieldLabel(context.t.home.cg.timeControl),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              GestureDetector(
                onTap: () => setState(() => _timed = false),
                child: Container(
                  width: 58,
                  decoration: BoxDecoration(
                    color: !_timed ? Palette.yellowFill12 : Palette.navy3,
                    borderRadius: AppRadii.brMd,
                    border: Border.all(
                      color: !_timed ? Palette.yellow : Palette.line,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: .center,
                    children: [
                      Text(
                        '∞',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1,
                          color: !_timed ? Palette.yellow : Palette.inkDim,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.t.home.cg.noLimit.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: !_timed ? Palette.yellow : Palette.inkDim,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _timed = true),
                  child: Opacity(
                    opacity: _timed ? 1 : .45,
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: Palette.navy3,
                        borderRadius: AppRadii.brMd,
                        border: Border.all(color: Palette.line),
                      ),
                      child: Column(
                        crossAxisAlignment: .start,
                        mainAxisSize: .min,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: .min,
                                children: [
                                  _timeField(
                                    value: _base,
                                    unit: context.t.home.cg.minUnit,
                                    onMinus: () => setState(() {
                                      _timed = true;
                                      if (_base > 1) _base--;
                                    }),
                                    onPlus: () => setState(() {
                                      _timed = true;
                                      if (_base < 180) _base++;
                                    }),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      '+',
                                      style: TextStyle(
                                        fontSize: 20,
                                        color: Palette.inkFaint,
                                      ),
                                    ),
                                  ),
                                  _timeField(
                                    value: _inc,
                                    unit: context.t.home.cg.secUnit,
                                    onMinus: () => setState(() {
                                      _timed = true;
                                      if (_inc > 0) _inc--;
                                    }),
                                    onPlus: () => setState(() {
                                      _timed = true;
                                      if (_inc < 60) _inc++;
                                    }),
                                  ),
                                ],
                              ),
                              _speedBadge(speed),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              for (final p in _popular)
                                _popularChip(p.$1, p.$2),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _speedBadge(String speed) {
    final color = _timed ? _speedColor(speed) : Palette.inkDim;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _timed ? color.withValues(alpha: .16) : Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        _timed
            ? _speedLabel(context.t, speed).toUpperCase()
            : context.t.home.cg.unlimited.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: .3,
          color: color,
        ),
      ),
    );
  }

  Widget _timeField({
    required int value,
    required String unit,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          _stepButton('−', onMinus),
          const SizedBox(width: 3),
          Column(
            mainAxisSize: .min,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  fontFamily: kDisplayFontFamily,
                  fontSize: 20,
                  height: 1.1,
                  color: Palette.yellow,
                ),
              ),
              Text(
                unit.toUpperCase(),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .3,
                  color: Palette.inkFaint,
                ),
              ),
            ],
          ),
          const SizedBox(width: 3),
          _stepButton('+', onPlus),
        ],
      ),
    );
  }

  Widget _stepButton(String glyph, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Palette.navy3,
          borderRadius: BorderRadius.all(Radius.circular(7)),
        ),
        child: Text(
          glyph,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            height: 1,
            color: Palette.yellow,
          ),
        ),
      ),
    );
  }

  Widget _popularChip(int b, int i) {
    final on = _timed && _base == b && _inc == i;

    return GestureDetector(
      onTap: () => setState(() {
        _timed = true;
        _base = b;
        _inc = i;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? Palette.yellowFill16 : Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(color: on ? Palette.lineStrong : Palette.line),
        ),
        child: Text(
          '$b+$i',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: on ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }

  // ---- fair-play -------------------------------------------------------

  Widget _fairPlay() {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Icon(homeIcon('shield'), size: 14, color: Palette.yellow),
            const SizedBox(width: 7),
            _FieldLabel(context.t.home.cg.fairPlay, padded: false),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(flex: 1, child: _fpOption('off', 'Off', 'No recording')),
            const SizedBox(width: 8),
            Expanded(
              flex: 17,
              child: _fpOption('full', 'Full', 'Cam · screen · mic'),
            ),
          ],
        ),
        if (_capture != 'off') ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: const BorderRadius.all(Radius.circular(11)),
              border: Border.all(color: Palette.line),
            ),
            child: Row(
              crossAxisAlignment: .start,
              children: [
                Icon(homeIcon('shield'), size: 13, color: Palette.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.t.home.cg.fairPlayNote,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: Palette.inkDim,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _fpOption(String key, String name, String sub) {
    final on = _capture == key;

    return GestureDetector(
      onTap: () => setState(() => _capture = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: on ? Palette.yellowFill08 : Palette.navy3,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: on ? Palette.yellow : Palette.line,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Palette.ink,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                sub,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Palette.inkFaint),
              ),
            ),
            if (key == 'full')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                  color: Palette.yellow,
                  borderRadius: BorderRadius.all(Radius.circular(5)),
                ),
                child: Text(
                  context.t.home.cg.rec.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .3,
                    color: Palette.onPrimary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---- opponent rating (visual) ----------------------------------------

  Widget _ratingRange() {
    final rating = ref.watch(currentUserProvider).value?.rating ?? 1263;

    return Column(
      crossAxisAlignment: .start,
      children: [
        _FieldLabel(context.t.home.cg.opponentRating),
        _RatingRangeSlider(
          rating: rating,
          low: _ratingLow,
          high: _ratingHigh,
          onChanged: (low, high) => setState(() {
            _ratingLow = low;
            _ratingHigh = high;
          }),
        ),
      ],
    );
  }

  // ---- footer ----------------------------------------------------------

  Widget _footer(bool insufficient) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.t.home.cg.yourBet,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Palette.inkDim),
              ),
            ),
            const SizedBox(width: 8),
            CoinAmount(
              amount: '$_amount',
              size: 15,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 11),
        if (insufficient)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              color: Palette.redFill16,
              borderRadius: const BorderRadius.all(Radius.circular(11)),
              border: Border.all(color: const Color(0x66FD6746)),
            ),
            child: Row(
              children: [
                Icon(
                  homeIcon('bolt'),
                  size: 16,
                  color: const Color(0xFFFFB3A2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        '${context.t.home.cg.needPrefix} ',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFB3A2),
                        ),
                      ),
                      Coin(size: 12, color: const Color(0xFFFFB3A2)),
                      Text(
                        ' ${(_amount - widget.balance).toStringAsFixed(0)} '
                        '${context.t.home.cg.needSuffix}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFB3A2),
                        ),
                      ),
                    ],
                  ),
                ),
                BlueButton(
                  onPressed: widget.onAddFunds,
                  child: Text(context.t.lobby.balanceCard.addFunds),
                ),
              ],
            ),
          )
        else
          GoldButton(
            onPressed: _creating ? null : _submit,
            expand: true,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              _creating ? context.t.home.cg.creating : context.t.home.cg.start,
            ),
          ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.padded = true});

  final String text;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: padded ? 9 : 0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: .3,
          color: Palette.ink,
        ),
      ),
    );
  }
}

/// `.cg-range` — a live dual-thumb range centred on the player's rating. The
/// left thumb sets how far below (0…750), the right how far above. The fill
/// spans the accepted band and the ticks show the resulting opponent ratings.
/// `.cg-range` — a live dual-thumb range centred on the player's rating. The
/// left thumb sets how far below (0…750), the right how far above. Drag (or tap)
/// anywhere on the track to move the nearest thumb; the fill spans the accepted
/// band and the ticks show the resulting opponent ratings.
class _RatingRangeSlider extends StatefulWidget {
  const _RatingRangeSlider({
    required this.rating,
    required this.low,
    required this.high,
    required this.onChanged,
  });

  final int rating;
  final int low;
  final int high;
  final void Function(int low, int high) onChanged;

  @override
  State<_RatingRangeSlider> createState() => _RatingRangeSliderState();
}

class _RatingRangeSliderState extends State<_RatingRangeSlider> {
  static const double _max = 750;
  static const double _pad =
      9; // keeps the knobs inside the box at the extremes
  static const double _trackTop = 26;
  static const double _knobTop = 22; // knob centre aligns with the track centre

  bool _dragLeft = true;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: LayoutBuilder(
        builder: (context, c) {
          final half = (c.maxWidth - _pad * 2) / 2;
          final centerX = _pad + half;
          final leftX = centerX - (widget.low / _max) * half;
          final rightX = centerX + (widget.high / _max) * half;

          int lowFromX(double x) =>
              ((centerX - x) / half * _max).clamp(0.0, _max).round();

          int highFromX(double x) =>
              ((x - centerX) / half * _max).clamp(0.0, _max).round();

          void onStart(DragStartDetails d) {
            final x = d.localPosition.dx;

            _dragLeft = (x - leftX).abs() <= (x - rightX).abs();
          }

          void onUpdate(DragUpdateDetails d) {
            final x = d.localPosition.dx;

            if (_dragLeft) {
              widget.onChanged(lowFromX(x), widget.high);
            } else {
              widget.onChanged(widget.low, highFromX(x));
            }
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: onStart,
            onHorizontalDragUpdate: onUpdate,
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // track
                  Positioned(
                    left: _pad,
                    right: _pad,
                    top: _trackTop,
                    child: Container(
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Palette.navy3,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                    ),
                  ),
                  // accepted band
                  Positioned(
                    left: leftX,
                    width: rightX - leftX,
                    top: _trackTop,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: kPrimaryGradient,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      child: SizedBox(height: 8),
                    ),
                  ),
                  // dynamic ticks above each knob
                  _tick(leftX, '${widget.rating - widget.low}'),
                  _tick(centerX, '${widget.rating}'),
                  _tick(rightX, '${widget.rating + widget.high}'),
                  // knobs: fixed "you" in the centre, draggable thumbs on the ends
                  _knob(centerX, you: true),
                  _knob(leftX),
                  _knob(rightX),
                  // range extents
                  const Positioned(
                    left: 0,
                    bottom: 0,
                    child: Text(
                      '−750',
                      style: TextStyle(fontSize: 11, color: Palette.inkFaint),
                    ),
                  ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: Text(
                      '+750',
                      style: TextStyle(fontSize: 11, color: Palette.inkFaint),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tick(double x, String text) => Positioned(
    left: x - 30,
    width: 60,
    top: 0,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 11, color: Palette.inkDim),
    ),
  );

  Widget _knob(double x, {bool you = false}) => Positioned(
    left: x - 8,
    top: _knobTop,
    child: Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: you ? Palette.yellow : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Palette.yellowDeep, width: 2),
      ),
    ),
  );
}
