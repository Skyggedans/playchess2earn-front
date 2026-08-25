import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// How much room an empty state is allowed to take, and how loudly it speaks.
///
/// The three are not arbitrary — each is an existing shape in this app that was
/// written out by hand somewhere. [line] is the muted placeholder inside a card
/// body, [compact] is the lobby's "nobody is waiting", [full] is the tournament
/// schedule's page-sized invitation to create one.
enum EmptyStateSize { line, compact, full }

enum EmptyStateAlignment { center, start }

/// Nothing here, said properly: what is missing, why, and what to do about it.
///
/// Written because the app had ~40 empty states in three tiers of care — four
/// designed ones with an icon and a way forward, one de-facto shared muted line,
/// nine private one-off classes, and about twenty bare `Text`s — so which of
/// them explained itself depended on who wrote it. This is the one shape they
/// all reduce to.
///
/// It draws no border of its own. The callers that want one already have their
/// own card ([SurfaceCard], `PfCard`, a bordered `Container`), and putting a
/// frame in here would mean a knob for turning it off in every one of them.
///
/// **An empty list and a failed load are different states.** Several call sites
/// used to render them identically, so a broken feed confidently claimed there
/// was nothing to show. Say which one it is; do not reach for the same widget
/// twice with different words.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.badge,
    this.action,
    this.footnote,
    this.size = EmptyStateSize.compact,
    this.alignment = EmptyStateAlignment.center,
    this.padding,
  });

  /// The muted one-liner inside a card body — the shape `PfMuted` has always
  /// been. No icon, no action: it is a caption, not a screen.
  const EmptyState.line(this.title, {super.key, this.subtitle, this.padding})
    : icon = null,
      badge = null,
      action = null,
      footnote = null,
      size = EmptyStateSize.line,
      alignment = EmptyStateAlignment.center;

  /// What is not here. Always said, in every size.
  final String title;

  /// Why, or what would put something here.
  final String? subtitle;

  /// Rendered as a bare glyph at [EmptyStateSize.compact] and as a [GlyphBadge]
  /// at [EmptyStateSize.full]. Ignored when [badge] is given.
  final IconData? icon;

  /// A custom mark — a `PieceMark`, a round badge — for the states whose
  /// illustration is part of their identity.
  final Widget? badge;

  /// The way out: a button, usually. Omit it when there genuinely isn't one;
  /// an action that cannot help is worse than no action.
  final Widget? action;

  /// A closing line under the action, uppercased. Rare.
  final String? footnote;

  final EmptyStateSize size;
  final EmptyStateAlignment alignment;

  /// Overrides the per-size default. For the odd host that brings its own.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isCentered = alignment == .center;
    final textAlign = isCentered ? TextAlign.center : TextAlign.start;
    final mark = _mark;

    return Padding(
      padding: padding ?? _defaultPadding,
      child: Column(
        crossAxisAlignment: isCentered ? .center : .start,
        mainAxisSize: .min,
        children: [
          if (mark != null) ...[mark, SizedBox(height: _markGap)],
          Text(title, textAlign: textAlign, style: _titleStyle),
          if (subtitle case final subtitle?) ...[
            SizedBox(height: _subtitleGap),
            Text(subtitle, textAlign: textAlign, style: _subtitleStyle),
          ],
          if (action case final action?) ...[
            SizedBox(height: _actionGap),
            action,
          ],
          if (footnote case final footnote?) ...[
            const SizedBox(height: 16),
            Text(
              footnote.toUpperCase(),
              textAlign: textAlign,
              style: AppText.label.copyWith(
                fontSize: 11.5,
                letterSpacing: 0.69,
                color: Palette.inkFaint,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The illustration, if this size draws one. [EmptyStateSize.line] never does.
  Widget? get _mark {
    if (badge != null) return badge;

    final icon = this.icon;

    if (icon == null) return null;

    return switch (size) {
      .line => null,
      .compact => Icon(icon, size: 28, color: Palette.inkFaint),
      .full => GlyphBadge(icon: icon, boxSize: 52),
    };
  }

  EdgeInsetsGeometry get _defaultPadding => switch (size) {
    .line => const EdgeInsets.symmetric(vertical: 24),
    .compact => const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
    .full => const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
  };

  TextStyle get _titleStyle => switch (size) {
    .line => AppText.bodyBold.copyWith(color: Palette.inkDim),
    .compact => AppText.bodyStrong,
    .full => AppText.h3,
  };

  TextStyle get _subtitleStyle => switch (size) {
    .line => AppText.caption,
    .compact => AppText.caption,
    .full => AppText.bodyDim,
  };

  double get _markGap => switch (size) {
    .line => 0,
    .compact => 12,
    .full => 16,
  };

  double get _subtitleGap => switch (size) {
    .line => 4,
    .compact => 6,
    .full => 8,
  };

  double get _actionGap => switch (size) {
    .line => 10,
    .compact => 14,
    .full => 18,
  };
}
