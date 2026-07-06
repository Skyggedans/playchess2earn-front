import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/overview_rail.dart';

Future<void> _pump(WidgetTester tester, User? aboutUser) async {
  final user = profileMe.copyWith(
    country: 'Kyiv, Ukraine',
    member: 'May 27, 2026',
  );

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 320,
              child: AboutCard(user: user, aboutUser: aboutUser, isOwn: false),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('renders real name, bio and only the set identity rows', (
    tester,
  ) async {
    const aboutUser = User(
      id: 7,
      email: 'winged@example.com',
      nickname: 'winged004',
      firstName: 'Grandmaster',
      lastName: 'Tester',
      bio: 'Blitz addict.',
      fide: '12803084',
      twitch: 'winged_chess',
      x: '@winged004',
    );

    await _pump(tester, aboutUser);

    // Real name/bio come from the entity, not the demo ProfileUser.
    expect(find.text('Grandmaster Tester'), findsOneWidget);
    expect(find.text('Lucas Anderson'), findsNothing);
    expect(find.text('Blitz addict.'), findsOneWidget);

    // Set links render (federation labelled, social handle only)...
    expect(find.text('FIDE'), findsOneWidget);
    expect(find.text('12803084'), findsOneWidget);
    expect(find.text('winged_chess'), findsOneWidget);
    expect(find.text('@winged004'), findsOneWidget);

    // ...unset links do not.
    expect(find.text('USCF'), findsNothing);
    expect(find.text('ECF'), findsNothing);
  });

  testWidgets('hides name/bio/links when the entity has none', (tester) async {
    const aboutUser = User(id: 1, email: 'a@b.c', nickname: 'anon');

    await _pump(tester, aboutUser);

    expect(find.text('Lucas Anderson'), findsNothing);
    expect(find.text('FIDE'), findsNothing);
    // Meta line still renders.
    expect(
      find.textContaining('member since May 27, 2026'),
      findsOneWidget,
    );
  });
}
