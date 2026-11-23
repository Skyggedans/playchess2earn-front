import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/pump_at.dart';
import 'translations_smoke.dart';

/// The site in Arabic (EG-808) — see [translationsSmoke] — and, with the
/// Arabic strings in place, still written right to left.
void main() {
  translationsSmoke(
    .ar,
    playersTitle: 'اللاعبون',
    gameSettingsTitle: 'تفضيلات اللعب',
  );

  for (final window in [390.0, 1440.0]) {
    testWidgets('the Arabic lobby reads right to left at ${window.toInt()}', (
      tester,
    ) async {
      await pumpAtWidth(
        tester,
        window,
        const HomePage(),
        locale: const Locale('ar'),
        scope: (shell) => ProviderScope(
          overrides: [currentUserProvider.overrideWith((ref) async => null)],
          child: shell,
        ),
      );

      for (final _ in Iterable<int>.generate(6)) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(HomePage))),
        TextDirection.rtl,
      );
    });
  }
}
