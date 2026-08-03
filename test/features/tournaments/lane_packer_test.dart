import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/lane_packer.dart';

/// The timeline's lane assignment.
///
/// Pure, so a packer that drops or overlaps a block shows up here rather than
/// in a screenshot nobody looked at closely.
void main() {
  test('nothing packs into nothing', () {
    expect(_pack(const []), isEmpty);
  });

  test('a single item takes the first lane', () {
    final packed = _pack([_span(9, 10)]);

    expect(packed.single.lane, 0);
  });

  test('items that do not overlap share one lane', () {
    final packed = _pack([_span(9, 10), _span(10, 11), _span(11, 12)]);

    expect(packed.map((it) => it.lane), everyElement(0));
  });

  test('overlapping items get lanes of their own', () {
    final packed = _pack([_span(9, 11), _span(10, 12), _span(10, 13)]);

    expect(packed.map((it) => it.lane).toSet(), {0, 1, 2});
  });

  test('a lane is reused as soon as it frees up', () {
    // Two clash at 9, then a third starts after the first has ended — it
    // belongs back in lane 0 rather than opening a third row.
    final packed = _pack([_span(9, 10), _span(9, 12), _span(10, 11)]);

    expect(LanePacker.laneCount(packed), 2);
  });

  test('events that merely touch share a lane', () {
    // One ending exactly as the next begins is not a clash. Treating it as one
    // would double the height of a back-to-back hourly schedule for nothing.
    final packed = _pack([_span(9, 10), _span(10, 11)]);

    expect(LanePacker.laneCount(packed), 1);
  });

  test('input order does not change the packing', () {
    final forwards = _pack([_span(9, 11), _span(10, 12), _span(13, 14)]);
    final backwards = _pack([_span(13, 14), _span(10, 12), _span(9, 11)]);

    expect(
      forwards.map((it) => (it.from, it.lane)),
      backwards.map((it) => (it.from, it.lane)),
    );
  });

  test('every item is placed exactly once', () {
    final spans = [
      _span(9, 12),
      _span(9, 10),
      _span(10, 11),
      _span(11, 13),
      _span(12, 14),
    ];

    final packed = _pack(spans);

    expect(packed, hasLength(spans.length));
    expect(packed.map((it) => it.item).toSet(), spans.toSet());
  });

  test('nothing in a lane overlaps anything else in it', () {
    final packed = _pack([
      _span(9, 12),
      _span(9, 10),
      _span(10, 11),
      _span(11, 13),
      _span(12, 14),
    ]);

    for (var lane = 0; lane < LanePacker.laneCount(packed); lane++) {
      final inLane = packed.where((it) => it.lane == lane).toList()
        ..sort((a, b) => a.from.compareTo(b.from));

      for (final (index, placement) in inLane.indexed) {
        if (index == 0) continue;

        expect(
          placement.from.isBefore(inLane[index - 1].to),
          isFalse,
          reason: 'lane $lane has an overlap',
        );
      }
    }
  });
}

List<LanePlacement<(DateTime, DateTime)>> _pack(
  List<(DateTime, DateTime)> spans,
) => LanePacker.pack(spans, from: (it) => it.$1, to: (it) => it.$2);

(DateTime, DateTime) _span(int fromHour, int toHour) =>
    (DateTime(2026, 8, 5, fromHour), DateTime(2026, 8, 5, toHour));
