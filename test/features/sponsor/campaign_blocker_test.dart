import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_enum_converters.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The reasons a launch is refused, as the client reads and words them.
///
/// A refusal the build does not know falls back to "not available right now",
/// which for a quiz still waiting on the platform is the wrong sentence: the
/// brand cannot do anything about it, but it can at least be told why.
void main() {
  group('the wire name maps to a blocker', () {
    const names = {
      'QUIZ_NOT_REVIEWED': 'quizNotReviewed',
      'BELOW_PACKAGE_MINIMUM': 'belowPackageMinimum',
      'YOUTH_MONEY_MISSION': 'youthMoneyMission',
      'EVENTS_ALREADY_RUN': 'eventsAlreadyRun',
    };

    for (final entry in names.entries) {
      test(entry.key, () {
        expect(blockerFromName(entry.key).name, entry.value);
      });
    }

    test('a name this build predates is still unknown', () {
      expect(
        blockerFromName('A_REFUSAL_FROM_THE_FUTURE'),
        CampaignBlocker.unknown,
      );
    });
  });

  group('the sentence says what is wrong', () {
    const sentences = {
      'quizNotReviewed': 'A quiz is waiting for platform review',
      'belowPackageMinimum': 'Below the package minimum: raise the budget.',
      'youthMoneyMission':
          "A youth event can't run money missions. Remove the money missions "
          'or the youth event.',
      'eventsAlreadyRun':
          'Every event in this campaign has already run; add an upcoming one '
          'or take them out.',
    };

    for (final entry in sentences.entries) {
      testWidgets(entry.key, (tester) async {
        late String text;

        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: darkTheme,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              supportedLocales: AppLocaleUtils.supportedLocales,
              home: Builder(
                builder: (context) {
                  text = blockerLabel(
                    context,
                    CampaignBlocker.values.byName(entry.key),
                  );

                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );

        expect(text, entry.value);
      });
    }
  });

  group('the package minimum names its figure', () {
    Future<String> label(WidgetTester tester, {double? minimum}) async {
      late String text;

      await tester.pumpWidget(
        TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Builder(
              builder: (context) {
                text = blockerLabel(
                  context,
                  CampaignBlocker.belowPackageMinimum,
                  minimum: minimum,
                );

                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      return text;
    }

    testWidgets('a known minimum is grouped into the sentence', (tester) async {
      expect(
        await label(tester, minimum: 2500),
        'Below the package minimum: raise the budget to ◎2,500.',
      );
    });

    testWidgets('an unknown minimum leaves the sentence bare', (tester) async {
      expect(
        await label(tester),
        'Below the package minimum: raise the budget.',
      );
    });
  });
}
