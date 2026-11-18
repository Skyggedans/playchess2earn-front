import 'package:chessground/chessground.dart' as cg;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/content/domain/variant_start_positions.dart';
import 'package:playchess2earn/src/features/content/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/domain/time_control_presets.dart';

import '../../support/pump_at.dart';

Future<void> _pump(WidgetTester tester, {double width = 1280}) => pumpAtWidth(
  tester,
  width,
  const VariantsGuidePage(),
  height: 9000,
  scope: (shell) => ProviderScope(
    overrides: [currentUserProvider.overrideWith((ref) async => null)],
    child: shell,
  ),
);

void main() {
  final variantNames = AppLocale.en.buildSync().game.gameVariant;

  String nameOf(GameVariant variant) => switch (variant) {
    .classic => variantNames.classic,
    .crazyHouse => variantNames.crazyHouse,
    .chess960 => variantNames.chess960,
    .kingOfTheHill => variantNames.kingOfTheHill,
    .threeCheck => variantNames.threeCheck,
    .atomic => variantNames.atomic,
    .antiChess => variantNames.antiChess,
    .horde => variantNames.horde,
    .racingKings => variantNames.racingKings,
  };

  testWidgets('every variant the app plays gets a card with its own name', (
    tester,
  ) async {
    await _pump(tester);

    for (final variant in GameVariant.values) {
      expect(find.text(nameOf(variant)), findsOneWidget, reason: variant.name);
    }
  });

  testWidgets('every card draws its variant\'s own starting position', (
    tester,
  ) async {
    await _pump(tester);

    final boards = tester
        .widgetList<cg.StaticChessboard>(find.byType(cg.StaticChessboard))
        .toList();

    expect(boards, hasLength(GameVariant.values.length));
    expect(
      boards.map((board) => board.fen).toSet(),
      GameVariant.values.map(variantStartFen).toSet(),
    );
  });

  testWidgets('a diagram is drawn at a real size, not collapsed', (
    tester,
  ) async {
    await _pump(tester, width: 390);

    for (final element in find.byType(cg.StaticChessboard).evaluate()) {
      final size = tester.getSize(find.byWidget(element.widget));

      expect(size.width, greaterThan(80));
      expect(size.height, size.width);
    }
  });

  test('the diagrams are the variants\' real starting positions', () {
    expect(
      variantStartFen(.classic),
      startsWith('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR'),
    );
    // Horde: thirty-six white pawns against Black's full army.
    expect('P'.allMatches(variantStartFen(.horde).split(' ').first).length, 36);
    // Racing Kings: both sides on the first two ranks, no pawns at all.
    expect(
      variantStartFen(.racingKings).split(' ').first,
      '8/8/8/8/8/8/krbnNBRK/qrbnNBRQ',
    );
    // Chess960: a shuffled back rank that is not the classic one.
    expect(variantStartFen(.chess960).split('/').first, isNot('rnbqkbnr'));
  });

  testWidgets('the time controls the app offers are listed, preset by preset', (
    tester,
  ) async {
    await _pump(tester);

    for (final (minutes, increment) in popularTimeControls) {
      expect(find.text('$minutes+$increment'), findsOneWidget);
    }
  });

  testWidgets('a phone gets the guide without overflowing', (tester) async {
    await _pump(tester, width: 360);

    expect(tester.takeException(), isNull);
    expect(find.text(nameOf(.racingKings)), findsOneWidget);
  });
}
