import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

const _viewer = User(id: 1, email: 'me@example.com', nickname: 'me');

TribunalResolvedCase _resolved({
  required int id,
  String accused = 'winged004',
  String? evidence,
  DateTime? resolvedAt,
}) => TribunalResolvedCase(
  id: id,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: accused,
  resolvedAt: resolvedAt ?? DateTime(2026, 10, 14, 9, 30),
  verdict: .guilty,
  penaltySummary: 'Rating reset',
  evidence: evidence,
  agree: 4,
  total: 4,
  panel: const [],
);

/// The archive as the server pages it: one page per call, each naming the
/// cursor for the next.
class _PagingRepository implements TribunalRepository {
  _PagingRepository({required this.pages});

  final List<TribunalArchivePage> pages;
  final asked = <String?>[];

  @override
  Future<TribunalArchivePage> getArchive({
    DateTime? from,
    String? after,
    int? size,
  }) async {
    asked.add(after);

    return pages[asked.length - 1];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

Future<void> _pump(
  WidgetTester tester,
  _PagingRepository repository, {
  int? initialCaseId,
}) async {
  // Tall, because the archive card sits well below the fold of the default
  // test viewport and a tap on an off-screen coordinate hits nothing at all.
  tester.view.physicalSize = const Size(420, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _viewer),
        openCasesProvider.overrideWith((ref) async => const []),
        moderatorStatusProvider.overrideWith(
          (ref) async => demoModeratorStatus,
        ),
        tribunalRepositoryProvider.overrideWithValue(repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 420,
                child: TribunalTab(initialCaseId: initialCaseId),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  final t = AppLocale.en.buildSync().user.profile.tribunal;

  /// `accused` and `resolvedAt` were sent, mapped, and drawn nowhere, so a row
  /// of the public record did not say who it was about or when it was decided.
  testWidgets('a row must say who the case was against and when', (
    tester,
  ) async {
    await _pump(
      tester,
      _PagingRepository(
        pages: [
          TribunalArchivePage(
            items: [_resolved(id: 101, accused: 'winged004')],
            hasMore: false,
          ),
        ],
      ),
    );

    expect(find.textContaining('winged004'), findsWidgets);
    expect(find.textContaining('Oct 14'), findsWidgets);
  });

  /// `evidence` is what the panel actually read, and the expanded case showed
  /// only the penalty line.
  testWidgets('an expanded case must show the evidence the panel read', (
    tester,
  ) async {
    await _pump(
      tester,
      _PagingRepository(
        pages: [
          TribunalArchivePage(
            items: [
              _resolved(id: 101, evidence: 'Average engine match 96% over 12'),
            ],
            hasMore: false,
          ),
        ],
      ),
    );

    expect(find.textContaining('Average engine match 96%'), findsOneWidget);
  });

  /// "Load more" has to append. Replacing the list is what an offset page does
  /// and is the reason this is a cursor.
  testWidgets('Load more must append the next page, asked for by cursor', (
    tester,
  ) async {
    final repository = _PagingRepository(
      pages: [
        TribunalArchivePage(
          items: [_resolved(id: 101)],
          hasMore: true,
          nextCursor: 'cursor-1',
        ),
        TribunalArchivePage(items: [_resolved(id: 102)], hasMore: false),
      ],
    );

    await _pump(tester, repository);

    expect(find.text('#101'), findsOneWidget);
    expect(find.text('#102'), findsNothing);

    await tester.ensureVisible(find.text(t.archiveLoadMore));
    await tester.tap(find.text(t.archiveLoadMore));
    await tester.pumpAndSettle();

    expect(repository.asked, [null, 'cursor-1']);
    expect(find.text('#101'), findsOneWidget);
    expect(find.text('#102'), findsOneWidget);
  });

  testWidgets('with nothing more to ask for there is no Load more', (
    tester,
  ) async {
    await _pump(
      tester,
      _PagingRepository(
        pages: [
          TribunalArchivePage(items: [_resolved(id: 101)], hasMore: false),
        ],
      ),
    );

    expect(find.text(t.archiveLoadMore), findsNothing);
  });

  /// The panel always expanded the newest case, so a link to a particular
  /// verdict could not open it.
  testWidgets('a named case is the one that opens, not the newest', (
    tester,
  ) async {
    await _pump(
      tester,
      _PagingRepository(
        pages: [
          TribunalArchivePage(
            items: [
              _resolved(id: 101, evidence: 'the newest'),
              _resolved(id: 102, evidence: 'the one asked for'),
            ],
            hasMore: false,
          ),
        ],
      ),
      initialCaseId: 102,
    );

    expect(find.textContaining('the one asked for'), findsOneWidget);
    expect(find.textContaining('the newest'), findsNothing);
  });
}
