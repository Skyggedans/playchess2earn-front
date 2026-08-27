import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_presence.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/presence_format.dart';

/// The meta-line segment that says whether somebody is there.
///
/// Three answers, and two of them look the same on screen for opposite reasons:
/// a null presence is "their privacy setting does not admit you", an offline
/// account with no stamp is "we have never seen them". Neither is "away", and
/// both draw nothing — because the alternative is asserting something about a
/// person that nobody knows.
Future<String> _label(
  WidgetTester tester,
  UserPresence? presence, {
  DateTime? now,
}) async {
  late String label;

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Builder(
          builder: (context) {
            label = presenceLabel(context, presence, now: now);

            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );

  return label;
}

void main() {
  final now = DateTime(2026, 8, 28, 21, 0);

  testWidgets('a viewer who may not know is told nothing', (tester) async {
    expect(await _label(tester, null, now: now), '');
  });

  testWidgets('somebody at the board says so', (tester) async {
    expect(
      await _label(tester, const UserPresence(isOnline: true), now: now),
      'Online now',
    );
  });

  testWidgets('an account online carries no stamp, and needs none', (
    tester,
  ) async {
    // The server withholds the stamp while somebody is connected, because it is
    // when their current session opened — "last seen 20 minutes ago" under a
    // green dot reads as a contradiction.
    final label = await _label(
      tester,
      UserPresence(
        isOnline: true,
        lastSeenAt: now.subtract(const Duration(minutes: 20)),
      ),
      now: now,
    );

    expect(label, 'Online now');
  });

  testWidgets('an account we have never seen says nothing rather than away', (
    tester,
  ) async {
    expect(
      await _label(tester, const UserPresence(isOnline: false), now: now),
      '',
    );
  });

  testWidgets('the buckets get coarser as they get older', (tester) async {
    Future<String> ago(Duration d) => _label(
      tester,
      UserPresence(isOnline: false, lastSeenAt: now.subtract(d)),
      now: now,
    );

    expect(await ago(const Duration(seconds: 20)), 'Last seen just now');
    expect(await ago(const Duration(minutes: 1)), 'Last seen 1 min ago');
    expect(await ago(const Duration(minutes: 59)), 'Last seen 59 min ago');
    expect(await ago(const Duration(minutes: 60)), 'Last seen 1 h ago');
    expect(await ago(const Duration(hours: 23)), 'Last seen 23 h ago');
    expect(await ago(const Duration(hours: 24)), 'Last seen 1 d ago');
    expect(await ago(const Duration(days: 6)), 'Last seen 6 d ago');
  });

  testWidgets('past a week it is a date, not a countdown', (tester) async {
    // "Last seen 4 days, 2 hours ago" is a surveillance readout; at that
    // distance the honest resolution is the day.
    final label = await _label(
      tester,
      UserPresence(isOnline: false, lastSeenAt: DateTime(2026, 8, 1)),
      now: now,
    );

    expect(label, startsWith('Last seen '));
    expect(label, contains('Aug'));
    expect(label, contains('2026'));
  });

  testWidgets('a stamp in the future reads as just now, never as a negative', (
    tester,
  ) async {
    // A device clock behind the server's, or a stamp written between the
    // response and this frame.
    final label = await _label(
      tester,
      UserPresence(
        isOnline: false,
        lastSeenAt: now.add(const Duration(minutes: 5)),
      ),
      now: now,
    );

    expect(label, 'Last seen just now');
  });
}
