import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/free_puzzle_card.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/piece_role.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

void main() {
  testWidgets('the free card is marked with the knight, not a puzzle icon', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FreePuzzleCard(
                dayStreak: 3,
                isAvailable: true,
                isBusy: false,
                onSolve: () {},
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump();

    final knight = find.byType(PieceMark);

    expect(knight, findsOneWidget);
    expect(tester.widget<PieceMark>(knight).role, PieceRole.knight);
    expect(tester.getSize(knight).width, greaterThan(20));
    expect(find.byIcon(Icons.extension_outlined), findsNothing);
  });
}
