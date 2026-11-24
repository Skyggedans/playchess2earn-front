import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_top_earners_card.dart';

import '../../support/pump_at.dart';
import 'players_fixtures.dart';

/// The weekly rail, and the one thing it must not do: pretend.
///
/// The backend keeps only players actually up on the week, so a quiet week is a
/// short rail or none at all. Six skeleton slots would say something false.
void main() {
  Future<void> pumpCard(WidgetTester tester, PlayersTopEarners rail) =>
      pumpAtWidth(
        tester,
        400,
        const PlayersTopEarnersCard(),
        scope: (shell) => ProviderScope(
          overrides: [
            playersTopEarnersProvider.overrideWith((ref) async => rail),
          ],
          child: shell,
        ),
        // The rail reads no width: this is room to render in, not a device.
        isScaled: false,
      );

  testWidgets('a full week lists every earner it was given', (tester) async {
    await pumpCard(
      tester,
      PlayersTopEarners(
        period: 'week',
        rows: IList([
          earner(rank: 1, nickname: 'Inventing_Invention', earned: 5486),
          earner(rank: 2, userId: 2, nickname: 'kingslayer_x', earned: 3520),
        ]),
      ),
    );

    expect(find.text('Biggest winners'), findsOneWidget);
    expect(find.text('This week ›'), findsOneWidget);
    expect(find.text('Inventing_Invention'), findsOneWidget);
    expect(find.text('5,486'), findsOneWidget);
    expect(find.text('kingslayer_x'), findsOneWidget);
  });

  testWidgets('a quiet week says so rather than showing empty slots', (
    tester,
  ) async {
    await pumpCard(
      tester,
      PlayersTopEarners(period: 'week', rows: const IListConst([])),
    );

    expect(find.text('Nobody is ahead on the week yet.'), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('a fall is red and points down', (tester) async {
    await pumpCard(
      tester,
      PlayersTopEarners(
        period: 'week',
        rows: IList([earner(earned: 5486, delta: -412)]),
      ),
    );

    expect(find.text('▼ 412'), findsOneWidget);
    expect(find.text('▲ 412'), findsNothing);
  });

  testWidgets('the sub-line is the country and the derived win rate', (
    tester,
  ) async {
    await pumpCard(
      tester,
      PlayersTopEarners(
        period: 'week',
        rows: IList([earner(country: 'NO', games: 14, wins: 10)]),
      ),
    );

    expect(find.text('NO · 71% win rate'), findsOneWidget);
  });
}
