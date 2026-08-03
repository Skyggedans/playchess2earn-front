/// One item placed on a timeline: which lane it sits in, and where.
class LanePlacement<T> {
  const LanePlacement({
    required this.item,
    required this.lane,
    required this.from,
    required this.to,
  });

  final T item;
  final int lane;
  final DateTime from;
  final DateTime to;
}

/// Packs overlapping intervals into as few lanes as possible.
///
/// The design's day view is four fixed lanes of blocks; the server never sends
/// a lane, because which row a tournament lands in is a fact about the other
/// tournaments on screen, not about that tournament. So it is computed here —
/// and computed as a pure function, because a packer that drops or overlaps a
/// block is a bug you want to see in a test rather than in a screenshot.
///
/// Greedy first-fit over items sorted by start time, which is optimal for
/// interval-graph colouring: an item takes the lowest lane whose last item has
/// already ended.
class LanePacker {
  const LanePacker._();

  /// Two events that merely touch — one ending exactly as the next begins —
  /// share a lane. Treating that as an overlap would double the height of a
  /// back-to-back hourly schedule for nothing.
  static List<LanePlacement<T>> pack<T>(
    List<T> items, {
    required DateTime Function(T) from,
    required DateTime Function(T) to,
  }) {
    final sorted = [...items]..sort((a, b) => from(a).compareTo(from(b)));

    final laneEnds = <DateTime>[];

    return sorted.map((item) {
      final start = from(item);
      final end = to(item);

      final lane = laneEnds.indexWhere((endsAt) => !endsAt.isAfter(start));

      if (lane == -1) {
        laneEnds.add(end);

        return LanePlacement(
          item: item,
          lane: laneEnds.length - 1,
          from: start,
          to: end,
        );
      }

      laneEnds[lane] = end;

      return LanePlacement(item: item, lane: lane, from: start, to: end);
    }).toList();
  }

  /// How many lanes [placements] occupies.
  static int laneCount<T>(List<LanePlacement<T>> placements) => placements.fold(
    0,
    (widest, placement) =>
        placement.lane + 1 > widest ? placement.lane + 1 : widest,
  );
}
