import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The detail rail only exists if it fits.
///
/// Its threshold used to be a round 1060, which the layout can never reach:
/// `contentMaxWidth` minus the filter rail leaves the board at most ~1076px, so
/// the column was dead code and no widget test could see it — they all mounted
/// the rail directly.
///
/// The page padding no longer enters this sum: it sits outside the cap, so the
/// column is `contentMaxWidth` wide the moment the window has room for it.
void main() {
  const filterRailWidth = 244.0;
  const filterRailGap = 24.0;
  const tableMinWidth = 720.0;
  const detailRailWidth = 260.0;
  const detailRailGap = 16.0;

  test(
    'the board never gets more than this, so the rail must fit inside it',
    () {
      final boardBudget =
          AppLayout.contentMaxWidth - filterRailWidth - filterRailGap;

      expect(boardBudget, 1076);
      expect(
        tableMinWidth + detailRailGap + detailRailWidth,
        lessThan(boardBudget),
      );
    },
  );

  test('and the table still gets its full width when the rail is open', () {
    final boardBudget =
        AppLayout.contentMaxWidth - filterRailWidth - filterRailGap;

    expect(
      boardBudget - detailRailGap - detailRailWidth,
      greaterThanOrEqualTo(tableMinWidth),
    );
  });

  /// Why the design's third column is not one.
  test('the design rail cannot coexist with the detail panel', () {
    const designRailWidth = 286.0;

    final boardBudget =
        AppLayout.contentMaxWidth - filterRailWidth - filterRailGap;

    // 286 + 260 + a full table is more than the board ever gets, at any window
    // size — which is why the two money cards live under the board instead.
    expect(
      designRailWidth +
          detailRailGap +
          detailRailWidth +
          detailRailGap +
          tableMinWidth,
      greaterThan(boardBudget),
    );
  });

  /// Why the table drops "Recent form" while the panel is open.
  test('all six columns need more room than the panel leaves', () {
    const rankWidth = 28.0;
    const ratingWidth = 82.0;
    const formWidth = 160.0;
    const earnedWidth = 114.0;
    const playWidth = 188.0;
    const gap = 16.0;
    const identityMinWidth = 200.0;

    final boardBudget =
        AppLayout.contentMaxWidth - filterRailWidth - filterRailGap;
    final withPanel = boardBudget - detailRailGap - detailRailWidth;

    final sixColumns =
        rankWidth +
        ratingWidth +
        formWidth +
        earnedWidth +
        playWidth +
        5 * gap +
        identityMinWidth;

    // The board on its own fits everything; with the panel open it does not,
    // and Recent form is the column that gives — the same one the design drops
    // first.
    expect(sixColumns, lessThanOrEqualTo(boardBudget));
    expect(sixColumns, greaterThan(withPanel));

    final fiveColumns =
        rankWidth +
        ratingWidth +
        earnedWidth +
        playWidth +
        4 * gap +
        identityMinWidth;

    expect(fiveColumns, lessThanOrEqualTo(withPanel));
  });
}
