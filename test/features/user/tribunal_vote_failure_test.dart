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

const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

/// Only `castVote` is ever reached: the three lists the tab reads are overridden
/// at their own providers, so anything else touching the wire is a miswiring and
/// [noSuchMethod] will say so rather than quietly return null.
class _VotingRepository implements TribunalRepository {
  _VotingRepository({required this.isRefusing});

  final bool isRefusing;
  var votes = 0;

  @override
  Future<void> castVote({
    required int caseId,
    required VoteChoice choice,
    required String rationale,
  }) async {
    votes += 1;

    if (isRefusing) throw Exception('refused');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

final _reviewable = TribunalCase(
  id: 99,
  type: .chatAbuse,
  title: 'Chat abuse',
  accusedMasked: 'x*****z',
  evidence: 'Chat transcript attached',
  votesIn: 2,
  votesNeeded: 5,
  closesAt: DateTime.now().add(const Duration(hours: 5)),
  canReview: true,
  hasVoted: false,
);

Future<_VotingRepository> _openVoteBox(
  WidgetTester tester, {
  required bool isRefusing,
}) async {
  final repository = _VotingRepository(isRefusing: isRefusing);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tribunalRepositoryProvider.overrideWithValue(repository),
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => [_reviewable]),
        // Empty on purpose: a resolved case renders its own "Guilty" badge,
        // and the only "Guilty" this test may reach is the choice chip.
        verdictArchiveProvider.overrideWith(
          () => _StubArchive(const <TribunalResolvedCase>[]),
        ),
        moderatorStatusProvider.overrideWith(
          (ref) async => demoModeratorStatus,
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 420, child: TribunalTab()),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  await tester.ensureVisible(find.text('Review case'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Review case'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Guilty'));
  await tester.enterText(
    find.byType(TextField),
    'The transcript shows repeated abuse after two warnings.',
  );
  await tester.pumpAndSettle();

  return repository;
}

void main() {
  testWidgets('a refused vote keeps the box, the choice and the rationale', (
    tester,
  ) async {
    // castVote used to be fired without await and without catch, and the box
    // closed on the tap: a rejected vote looked exactly like a sealed one, and
    // twenty characters of mandatory rationale went with it.
    final repository = await _openVoteBox(tester, isRefusing: true);

    await tester.tap(find.text('Seal my vote'));
    await tester.pumpAndSettle();

    expect(repository.votes, 1);
    expect(
      find.text('Your vote was not recorded — try sealing it again'),
      findsOneWidget,
    );
    expect(find.text('Seal my vote'), findsOneWidget);
    expect(
      find.textContaining('The transcript shows repeated abuse'),
      findsOneWidget,
    );
  });

  testWidgets('a vote the server takes closes the box', (tester) async {
    final repository = await _openVoteBox(tester, isRefusing: false);

    await tester.tap(find.text('Seal my vote'));
    await tester.pumpAndSettle();

    expect(repository.votes, 1);
    expect(find.text('Seal my vote'), findsNothing);
    expect(
      find.text('Your vote was not recorded — try sealing it again'),
      findsNothing,
    );
  });
}

/// One fixed page, so the paged notifier can be overridden with a known
/// answer and nothing asks for a second one (EG-657).
class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
