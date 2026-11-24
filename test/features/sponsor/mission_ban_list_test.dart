import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/mission_ban_list.dart';

/// What no mission will ever be bought for, said the same way wherever a
/// brand or a visitor meets the catalog.
void main() {
  testWidgets('says what is never in the catalog and gives the three reasons', (
    tester,
  ) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: MissionBanList()),
        ),
      ),
    );

    expect(find.byKey(E2eKeys.sponsorBanList), findsOneWidget);
    expect(
      find.text('✕ Never in the catalog: missions that change how people play'),
      findsOneWidget,
    );
    expect(
      find.text('“Win a game with the Scandinavian Defence”'),
      findsOneWidget,
    );
    expect(find.text('“Win 2 games in a row”'), findsOneWidget);
    expect(find.text('“Finish in the top 10”'), findsOneWidget);
    expect(
      find.textContaining(
        'pays for choices on the board, which distorts rated play',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'pays for results, which invites collusion and sandbagging',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'duplicates the prize pool and puts pressure on results',
      ),
      findsOneWidget,
    );
  });
}
