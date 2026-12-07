import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/kickstarter/data/datasources/kickstarter_ref_local_datasource.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/first_touch_ref.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _day0 = DateTime.utc(2026, 12, 7, 12);

/// The creator who sent a visitor first is the one credited (EG-874): a ref
/// tag is kept for 30 days and not replaced inside them.
void main() {
  group('the first-touch rule', () {
    test('a first tag is kept, lowercased', () {
      final kept = firstTouch(
        stored: null,
        incoming: 'ChessQueen-YT',
        now: _day0,
      );

      expect(kept, FirstTouchRef(tag: 'chessqueen-yt', at: _day0));
    });

    test('a second tag inside 30 days does not replace the first', () {
      final first = FirstTouchRef(tag: 'chessqueen-yt', at: _day0);

      expect(
        firstTouch(
          stored: first,
          incoming: 'pawnstar-tt',
          now: _day0.add(const Duration(days: 29)),
        ),
        first,
      );
    });

    test('after 30 days the next tag takes over', () {
      final first = FirstTouchRef(tag: 'chessqueen-yt', at: _day0);
      final later = _day0.add(const Duration(days: 31));

      expect(
        firstTouch(stored: first, incoming: 'pawnstar-tt', now: later),
        FirstTouchRef(tag: 'pawnstar-tt', at: later),
      );
    });

    test('an expired tag with nothing new is forgotten', () {
      final first = FirstTouchRef(tag: 'chessqueen-yt', at: _day0);

      expect(
        firstTouch(
          stored: first,
          incoming: null,
          now: _day0.add(const Duration(days: 31)),
        ),
        isNull,
      );
    });

    test('a malformed tag is never stored', () {
      for (final bad in ['', '  ', 'a b', '<script>', 'x' * 65, '-lead']) {
        expect(
          firstTouch(stored: null, incoming: bad, now: _day0),
          isNull,
          reason: bad,
        );
      }
    });
  });

  group('the stored tag', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('survives a reload and keeps the first touch', () async {
      const store = KickstarterRefLocalDataSource();

      await store.remember('chessqueen-yt', now: _day0);
      await store.remember(
        'pawnstar-tt',
        now: _day0.add(const Duration(days: 2)),
      );

      expect(
        await store.current(now: _day0.add(const Duration(days: 3))),
        'chessqueen-yt',
      );
    });

    test('reads as none once 30 days have passed', () async {
      const store = KickstarterRefLocalDataSource();

      await store.remember('chessqueen-yt', now: _day0);

      expect(
        await store.current(now: _day0.add(const Duration(days: 31))),
        isNull,
      );
    });
  });
}
