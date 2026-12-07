import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';

/// The variants the picker heads with, in the order [variants] gives them.
const _popularVariants = {
  GameVariant.classic,
  GameVariant.chess960,
  GameVariant.antiChess,
};

/// Opens the game type picker over [variants] with [selected] marked, and
/// completes with the variant picked, or null when it was closed without one
/// (EG-886).
///
/// Wider than a tablet it is a panel of cards; on a phone or a small tablet a
/// bottom sheet of rows, which never scrolls sideways. The window decides, as
/// it is the kind of device and not the form's own room that says whether a
/// sheet or a dialog is the native gesture.
Future<GameVariant?> showGameVariantPicker(
  BuildContext context, {
  required GameVariant selected,
  required List<GameVariant> variants,
}) {
  final screen = MediaQuery.sizeOf(context);

  if (screen.width > Breakpoints.tablet) {
    return showDialog<GameVariant>(
      context: context,
      barrierColor: Palette.overlayScrim,
      builder: (_) =>
          GameVariantPickerPanel(selected: selected, variants: variants),
    );
  }

  return showModalBottomSheet<GameVariant>(
    context: context,
    backgroundColor: Palette.navy2,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(maxHeight: screen.height * .9),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) =>
        GameVariantPickerSheet(selected: selected, variants: variants),
  );
}

/// The picker on a wide screen: every variant as a card, three or two to a
/// row.
class GameVariantPickerPanel extends StatelessWidget {
  const GameVariantPickerPanel({
    super.key,
    required this._selected,
    required this._variants,
  });

  final GameVariant _selected;
  final List<GameVariant> _variants;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: E2eKeys.gameVariantPanel,
      backgroundColor: Palette.navy1,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: LayoutBuilder(
            builder: (context, constraints) => _PickerBody(
              selected: _selected,
              variants: _variants,
              columns: constraints.maxWidth >= 600 ? 3 : 2,
            ),
          ),
        ),
      ),
    );
  }
}

/// The picker on a phone: one compact row per variant, full width, so no name
/// or rule is ever cut and nothing scrolls sideways.
class GameVariantPickerSheet extends StatelessWidget {
  const GameVariantPickerSheet({
    super.key,
    required this._selected,
    required this._variants,
  });

  final GameVariant _selected;
  final List<GameVariant> _variants;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      key: E2eKeys.gameVariantSheet,
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: _PickerBody(
          selected: _selected,
          variants: _variants,
          columns: 1,
        ),
      ),
    );
  }
}

/// Title, the Popular and Variants groups and the link to the guide. A single
/// column lays each variant out as a row; more than one as cards.
class _PickerBody extends StatelessWidget {
  const _PickerBody({
    required this._selected,
    required this._variants,
    required this._columns,
  });

  final GameVariant _selected;
  final List<GameVariant> _variants;
  final int _columns;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.home.cg;
    final popular = _variants.where(_popularVariants.contains).toList();

    final rest = _variants
        .where((variant) => !_popularVariants.contains(variant))
        .toList();

    // Popped through the picker's own navigator, so the picker closes and not
    // the page under it.
    void pick(GameVariant variant) => Navigator.of(context).pop(variant);

    void openGuide() {
      final router = GoRouter.of(context);

      Navigator.of(context).pop();
      router.go(const VariantsGuideRoute().location);
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.variantsTitle(n: _variants.length),
                style: AppText.h3,
              ),
            ),
            IconButton(
              tooltip: l10n.variantsClose,
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: Palette.inkDim),
            ),
          ],
        ),
        for (final (title, group) in [
          (l10n.variantsPopular, popular),
          (l10n.variantsOther, rest),
        ])
          if (group.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(title, style: AppText.fieldLabel),
            const SizedBox(height: 8),
            _VariantGrid(
              variants: group,
              selected: _selected,
              columns: _columns,
              onPick: pick,
            ),
          ],
        const SizedBox(height: 12),
        Align(
          alignment: .centerLeft,
          child: TextButton.icon(
            onPressed: openGuide,
            icon: const Icon(Icons.menu_book_rounded, size: 16),
            label: Text(l10n.variantsGuide),
          ),
        ),
      ],
    );
  }
}

class _VariantGrid extends StatelessWidget {
  const _VariantGrid({
    required this._variants,
    required this._selected,
    required this._columns,
    required this._onPick,
  });

  final List<GameVariant> _variants;
  final GameVariant _selected;
  final int _columns;
  final ValueChanged<GameVariant> _onPick;

  @override
  Widget build(BuildContext context) {
    if (_columns == 1) {
      return Column(
        crossAxisAlignment: .stretch,
        spacing: 6,
        children: [
          for (final variant in _variants)
            _VariantRow(
              variant: variant,
              isSelected: variant == _selected,
              onTap: () => _onPick(variant),
            ),
        ],
      );
    }

    final rows = List.generate(
      (_variants.length / _columns).ceil(),
      (row) => _variants.skip(row * _columns).take(_columns).toList(),
    );

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 10,
      children: [
        for (final row in rows)
          // One height per row of cards, however many lines each rule takes.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              spacing: 10,
              children: [
                for (final variant in row)
                  Expanded(
                    child: _VariantCard(
                      variant: variant,
                      isSelected: variant == _selected,
                      onTap: () => _onPick(variant),
                    ),
                  ),
                for (final _ in Iterable<int>.generate(_columns - row.length))
                  const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
      ],
    );
  }
}

/// A variant as a card on the wide panel: glyph, name, rule and tags.
class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this._variant,
    required this._isSelected,
    required this._onTap,
  });

  final GameVariant _variant;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return _VariantTarget(
      variant: _variant,
      isSelected: _isSelected,
      onTap: _onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              _VariantGlyph(variant: _variant, isSelected: _isSelected),
              const Spacer(),
              if (_isSelected) const _SelectedMark(),
            ],
          ),
          const SizedBox(height: 10),
          Text(_variant.label(context), style: AppText.bodyStrong),
          const SizedBox(height: 2),
          Text(
            _variant.description(context),
            style: AppText.caption.copyWith(fontSize: 12),
          ),
          if (botVariants.contains(_variant)) ...[
            const SizedBox(height: 8),
            const _BotTag(),
          ],
        ],
      ),
    );
  }
}

/// A variant as a compact row in the phone sheet: glyph · name and tags ·
/// rule.
class _VariantRow extends StatelessWidget {
  const _VariantRow({
    required this._variant,
    required this._isSelected,
    required this._onTap,
  });

  final GameVariant _variant;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return _VariantTarget(
      variant: _variant,
      isSelected: _isSelected,
      onTap: _onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _VariantGlyph(variant: _variant, isSelected: _isSelected),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: .center,
                  children: [
                    Text(_variant.label(context), style: AppText.bodyStrong),
                    if (botVariants.contains(_variant)) const _BotTag(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _variant.description(context),
                  style: AppText.caption.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          if (_isSelected) ...[const SizedBox(width: 8), const _SelectedMark()],
        ],
      ),
    );
  }
}

/// The tappable, selectable frame both the card and the row are drawn in.
class _VariantTarget extends StatelessWidget {
  const _VariantTarget({
    required this._variant,
    required this._isSelected,
    required this._onTap,
    required this._padding,
    required this._child,
  });

  final GameVariant _variant;
  final bool _isSelected;
  final VoidCallback _onTap;
  final EdgeInsets _padding;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: _isSelected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: E2eKeys.gameVariantOption(_variant.name),
          behavior: .opaque,
          onTap: _onTap,
          child: Container(
            padding: _padding,
            decoration: BoxDecoration(
              color: _isSelected ? Palette.yellowFill12 : Palette.navy3,
              borderRadius: AppRadii.brMd,
              border: Border.all(
                color: _isSelected ? Palette.yellow : Palette.line,
              ),
            ),
            child: _child,
          ),
        ),
      ),
    );
  }
}

class _VariantGlyph extends StatelessWidget {
  const _VariantGlyph({required this._variant, required this._isSelected});

  final GameVariant _variant;
  final bool _isSelected;

  @override
  Widget build(BuildContext context) {
    return GlyphBadge(
      glyph: GameVariantIcon(
        variant: _variant,
        size: 17,
        color: _variant.color,
      ),
      boxSize: 30,
      background: _isSelected ? Palette.yellowFill20 : Palette.navy1,
      radius: const BorderRadius.all(Radius.circular(8)),
    );
  }
}

class _SelectedMark extends StatelessWidget {
  const _SelectedMark();

  @override
  Widget build(BuildContext context) {
    return const Icon(
      Icons.check_circle_rounded,
      size: 18,
      color: Palette.yellow,
    );
  }
}

/// "Bot available": the computer plays this variant (EG-882/883), so a free
/// search that finds nobody can still be played.
class _BotTag extends StatelessWidget {
  const _BotTag();

  @override
  Widget build(BuildContext context) {
    return Pill(
      background: Palette.blueFill16,
      foreground: Palette.blueBright,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(
        mainAxisSize: .min,
        spacing: 4,
        children: [
          const Icon(Icons.smart_toy_rounded, size: 11),
          Flexible(
            child: Text(
              context.t.home.cg.variantsBot,
              style: AppText.badge.copyWith(color: Palette.blueBright),
            ),
          ),
        ],
      ),
    );
  }
}
