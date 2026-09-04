import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_stats_format.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';

import 'profile_fixtures.dart';

/// Five tiles, five separate requests, and no reason they all answer.
///
/// A null figure means "this one did not come back" — which used to be
/// indistinguishable from "it has not been asked yet", because the header held
/// a fixture persona and filled the gaps from it. Every gap is now a dash, and
/// the tiles that did answer are unaffected by the ones that did not.
Future<void> _pump(WidgetTester tester, {required bool isBroken}) async {
  await tester.binding.setSurfaceSize(const Size(1400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileHeader(
                user: profileUserFixture(
                  name: 'susanin',
                  games: 138,
                  timePlayed: '9 h 12 m',
                  completed: '97%',
                  // The two whose endpoints are separate calls: earnings and
                  // the follower count.
                  earned: isBroken ? null : 240,
                  followers: isBroken ? null : 31,
                ),
                userId: 7,
                isOwn: false,
                onReputationTap: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('every figure that answered is shown', (tester) async {
    await _pump(tester, isBroken: false);

    expect(find.text('138'), findsOneWidget);
    expect(find.text('9 h 12 m'), findsOneWidget);
    expect(find.text('97%'), findsOneWidget);
    expect(find.text('240'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(find.text(unknownStat), findsNothing);
  });

  testWidgets('the two that did not answer are dashes, and only those two', (
    tester,
  ) async {
    // A dash is true whether the request failed or is still in flight, and
    // those are the same picture to look at. Inventing $1,240 was not.
    await _pump(tester, isBroken: true);

    expect(find.text(unknownStat), findsNWidgets(2));

    expect(find.text('138'), findsOneWidget);
    expect(find.text('9 h 12 m'), findsOneWidget);
    expect(find.text('97%'), findsOneWidget);

    expect(find.text('240'), findsNothing);
    expect(find.text('31'), findsNothing);
    expect(find.textContaining('1,240'), findsNothing);
  });
}
