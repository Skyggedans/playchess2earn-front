import 'dart:async';

import 'package:clock/clock.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// Collects the impressions and clicks of brand placements and sends them in
/// batches, fire-and-forget (EG-785).
///
/// A placement reports on every mount, and a screen can mount the same one
/// many times over — a rebuilt list, a revisited tab, a page that reads itself
/// again. The beacon keeps one of each event per [repeatWindow], the same
/// window the server dedups on, so a viewer scrolling past a band ten times
/// costs one request line, not ten. The server still has the last word: it
/// drops a repeat from the same viewer whatever this sends.
///
/// Batched rather than sent one by one: a lobby draws several brands at once,
/// and they leave together [flushDelay] after the first, or at once when a
/// batch reaches [maxBatch] — the server's own cap.
class SponsorBeacon {
  SponsorBeacon({
    required this._send,
    this.flushDelay = const Duration(seconds: 2),
    this.repeatWindow = const Duration(minutes: 30),
  });

  /// The most events the server takes in one batch.
  static const int maxBatch = 20;

  final Future<void> Function(List<SponsorBeaconEvent> events) _send;

  /// How long the first event of a batch waits for company.
  final Duration flushDelay;

  /// How long one event, once queued, is not queued again.
  final Duration repeatWindow;

  final List<SponsorBeaconEvent> _pending = [];
  final Map<SponsorBeaconEvent, DateTime> _queuedAt = {};
  Timer? _timer;

  /// [brand]'s [placement] was drawn for the viewer.
  void impression(String brand, SponsorBeaconPlacement placement) => _report(
    SponsorBeaconEvent(brand: brand, placement: placement, kind: .impression),
  );

  /// The viewer followed [brand]'s [placement] to the brand.
  void click(String brand, SponsorBeaconPlacement placement) => _report(
    SponsorBeaconEvent(brand: brand, placement: placement, kind: .click),
  );

  /// Sends whatever is queued now, without waiting for [flushDelay].
  void flush() {
    _timer?.cancel();
    _timer = null;

    if (_pending.isEmpty) return;

    final batch = List.of(_pending);

    _pending.clear();
    unawaited(_send(batch));
  }

  /// Drops what is queued: the app is going away, and a count is not worth
  /// holding it open for.
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _pending.clear();
  }

  void _report(SponsorBeaconEvent event) {
    final now = clock.now();
    final queuedAt = _queuedAt[event];

    if (queuedAt != null && now.difference(queuedAt) < repeatWindow) return;

    _queuedAt[event] = now;
    _pending.add(event);

    if (_pending.length >= maxBatch) {
      flush();

      return;
    }

    _timer ??= Timer(flushDelay, flush);
  }
}
