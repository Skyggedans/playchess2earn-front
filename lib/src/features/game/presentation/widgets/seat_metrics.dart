import 'package:flutter/widgets.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

/// The sizes of a player's plate on the compact tiers — camera tile,
/// microphone badge and inline clock — by the window's width
/// (`game-improved/styles.css`: 723-734 for a tablet, 769-771 for ≤560).
///
/// Measured from the window, like the page's own tier, so the bar's players
/// and the ones hugging the board can never disagree about which rung they
/// are on.
@immutable
class SeatMetrics {
  const SeatMetrics._({
    required this.tileSize,
    required this.badgeSize,
    required this.clockFontSize,
    required this.clockPadding,
    required this.isTight,
  });

  /// 701–1024 in the mockup: room for a bigger camera and clock.
  static const tablet = SeatMetrics._(
    tileSize: 54,
    badgeSize: 18,
    clockFontSize: 19,
    clockPadding: EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    isTight: false,
  );

  static const phone = SeatMetrics._(
    tileSize: 44,
    badgeSize: 14,
    clockFontSize: 16,
    clockPadding: EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    isTight: false,
  );

  /// A small phone: the name gives way before the clock does.
  static const tight = SeatMetrics._(
    tileSize: 32,
    badgeSize: 14,
    clockFontSize: 15,
    clockPadding: EdgeInsets.symmetric(horizontal: 5, vertical: 4),
    isTight: true,
  );

  static SeatMetrics of(double windowWidth) => switch (windowWidth) {
    > Breakpoints.phone => tablet,
    > Breakpoints.smallPhone => phone,
    _ => tight,
  };

  /// The window's metrics for a strip [stripWidth] wide, stepped down while
  /// the strip is too narrow for them: beside a tablet's side rail the board
  /// column is narrower than a phone's whole page, and the window's tablet
  /// tile and clock left the name no room at all (EG-799).
  static SeatMetrics forStrip({
    required double windowWidth,
    required double stripWidth,
  }) {
    final byStrip = switch (stripWidth) {
      >= 360 => tablet,
      >= 280 => phone,
      _ => tight,
    };

    final byWindow = of(windowWidth);

    return _ladder.indexOf(byStrip) < _ladder.indexOf(byWindow)
        ? byStrip
        : byWindow;
  }

  /// The rungs from the tightest up.
  static const _ladder = [tight, phone, tablet];

  final double tileSize;
  final double badgeSize;
  final double clockFontSize;
  final EdgeInsets clockPadding;

  /// Tighter padding around the plates, too.
  final bool isTight;
}
