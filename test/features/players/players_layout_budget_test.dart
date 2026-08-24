import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The detail rail only exists if it fits.
///
/// Its threshold used to be a round 1060, which the layout can never reach:
/// `contentMaxWidth` minus the page padding minus the filter rail leaves the
/// board at most ~1008px, so the column was dead code and no widget test could
/// see it — they all mounted the rail directly.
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
          AppLayout.contentMaxWidth -
          AppLayout.contentSidePadding * 2 -
          filterRailWidth -
          filterRailGap;

      expect(boardBudget, 1008);
      expect(
        tableMinWidth + detailRailGap + detailRailWidth,
        lessThan(boardBudget),
      );
    },
  );

  test('and the table still gets its full width when the rail is open', () {
    final boardBudget =
        AppLayout.contentMaxWidth -
        AppLayout.contentSidePadding * 2 -
        filterRailWidth -
        filterRailGap;

    expect(
      boardBudget - detailRailGap - detailRailWidth,
      greaterThanOrEqualTo(tableMinWidth),
    );
  });
}
