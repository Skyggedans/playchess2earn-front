import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/pages/appeal_page.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _caseId = 1531;

User _lockedUser({int? caseId = _caseId, DateTime? lockedUntil}) => User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: DateTime(2026, 6, 12, 21, 40),
    lockedUntil: lockedUntil,
    caseId: caseId,
  ),
);

User _unlockedUser() =>
    const User(id: 7, email: 'a@example.com', nickname: 'winged004');

/// Nothing filed yet, and nothing in the way.
AppealState _canAppeal() => AppealState(
  originalCaseId: _caseId,
  canAppeal: true,
  minStatementChars: 40,
  appealDeadline: DateTime(2026, 6, 26, 21, 40),
);

AppealState _blocked(AppealBlockReason reason) => AppealState(
  originalCaseId: _caseId,
  canAppeal: false,
  blockedBy: reason,
  minStatementChars: 40,
);

AppealState _inReview() => AppealState(
  originalCaseId: _caseId,
  // Filing flips this to false with ALREADY_APPEALED; the screen must read the
  // filed appeal, not the refusal.
  canAppeal: false,
  blockedBy: AppealBlockReason.alreadyAppealed,
  minStatementChars: 40,
  appealCaseId: 1600,
  appealStatus: TribunalCaseStatus.open,
  appealFiledAt: DateTime(2026, 6, 13, 14, 2),
  appealVotesIn: 3,
  appealVotesNeeded: 5,
  appealClosesAt: DateTime(2026, 6, 16, 14, 2),
);

AppealState _decided(Verdict outcome) => AppealState(
  originalCaseId: _caseId,
  canAppeal: false,
  blockedBy: AppealBlockReason.alreadyAppealed,
  minStatementChars: 40,
  appealCaseId: 1600,
  appealStatus: TribunalCaseStatus.resolved,
  appealFiledAt: DateTime(2026, 6, 13, 14, 2),
  appealOutcome: outcome,
  overturnedAt: outcome == Verdict.notGuilty
      ? DateTime(2026, 6, 16, 9, 12)
      : null,
);

/// Only `submitAppeal` is reached: every read the page makes is overridden at
/// its own provider, so anything else touching the wire is a miswiring and
/// [noSuchMethod] says so rather than quietly returning null.
class _AppealingRepository implements TribunalRepository {
  _AppealingRepository({this.gate, this.failing = const {}});

  /// Holds every upload half-sent until completed, so a test can look at the
  /// form mid-way.
  final Completer<void>? gate;

  /// Names of files the server refuses.
  final Set<String> failing;

  final filed = <({int caseId, String statement})>[];
  final uploaded = <({int appealCaseId, String name, String contentType})>[];

  @override
  Future<AppealState> submitAppeal({
    required int caseId,
    required String statement,
  }) async {
    filed.add((caseId: caseId, statement: statement));

    return _inReview();
  }

  @override
  Future<AppealAttachment> uploadAppealAttachment({
    required int appealCaseId,
    required AppealEvidenceFile file,
    void Function(double sent)? onProgress,
  }) async {
    onProgress?.call(0.5);

    await gate?.future;

    if (failing.contains(file.name)) throw StateError('refused');

    uploaded.add((
      appealCaseId: appealCaseId,
      name: file.name,
      contentType: file.contentType,
    ));
    onProgress?.call(1);

    return AppealAttachment(
      id: uploaded.length,
      fileName: file.name,
      contentType: file.contentType,
      sizeBytes: file.sizeBytes,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// The signed-in session, read through the auth controller as the app reads
/// it, counting every read: an upheld appeal has to re-read it, or the lock
/// the server already lifted would still stand here.
class _Session extends AuthController {
  _Session(this._user, this._onRead);

  final User _user;
  final void Function() _onRead;

  @override
  FutureOr<User?> build() {
    _onRead();

    return _user;
  }
}

/// The player's own history, and whatever the export then asked for.
class _HistoryRepository implements ProfileGamesRepository {
  @override
  Future<void> bookmark(String gameId) async {}

  @override
  Future<void> unbookmark(String gameId) async {}

  List<String>? exported;

  @override
  Future<List<ProfileGame>> getUserGames(int userId) async => [
    for (final id in ['g-1', 'g-2'])
      ProfileGame(
        id: id,
        variant: .classic,
        speed: .blitz,
        timeBase: 300000,
        timeIncrement: 0,
        opponentNickname: 'frosted_bishop',
        opponentRating: 1300,
        side: .white,
        winnerSide: .white,
        ratingDelta: 8,
        stake: 10,
        money: 10,
        playedAt: DateTime(2026, 6, 11),
      ),
  ];

  @override
  Future<String> exportPgn(List<String> gameIds) async {
    exported = gameIds;

    return '[Event "x"]\n\n1. e4 *\n';
  }
}

/// The file the export handed to the platform.
class _RecordingSaver {
  String? filename;

  Future<void> call({
    required String filename,
    required String text,
    required String mimeType,
  }) async {
    this.filename = filename;
  }
}

/// The file dialog, answering with whatever the test chose.
class _Picker implements AppealEvidencePicker {
  _Picker(this.picks);

  /// One answer per opening of the dialog, in order.
  final List<List<PickedEvidence>> picks;

  @override
  Future<List<PickedEvidence>> pick() async =>
      picks.isEmpty ? const [] : picks.removeAt(0);
}

PickedEvidence _picked(String name, {int size = 2048}) =>
    PickedEvidence(name: name, bytes: Uint8List(size));

AppealAttachments _attachments([List<AppealAttachment> files = const []]) =>
    AppealAttachments(
      attachments: files,
      maxFiles: 5,
      maxFileBytes: appealMaxFileBytes,
      acceptedContentTypes: const [
        'image/jpeg',
        'image/png',
        'image/webp',
        'application/pdf',
        'text/plain',
      ],
    );

/// The case being appealed, as the archive has it.
TribunalResolvedCase _original() => TribunalResolvedCase(
  id: _caseId,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 12, 21, 40),
  verdict: .guilty,
  penaltySummary: '',
  agree: 4,
  total: 5,
  panel: const [],
);

/// The appeal's own case in the archive: the fresh panel, every vote public.
TribunalResolvedCase _freshPanel({
  required Verdict verdict,
  required int agree,
  required int total,
  List<TribunalPanelist> panel = const [],
}) => TribunalResolvedCase(
  id: 1600,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 16, 9, 12),
  verdict: verdict,
  penaltySummary: '',
  agree: agree,
  total: total,
  panel: panel,
  appealOfCaseId: _caseId,
);

/// The page at `/appeal` behind a real router — its buttons navigate — with
/// every read it makes overridden.
///
/// [onSessionRead] reads the session through a fake auth controller, as the
/// app does, instead of handing the page a fixed user.
Future<void> _pump(
  WidgetTester tester, {
  required User user,
  AppealState? state,
  Object? error,
  AppealState? mine,
  TribunalResolvedCase? freshPanel,
  TribunalRepository? repository,
  ProfileGamesRepository? games,
  _RecordingSaver? saver,
  void Function()? onSessionRead,
  AppealEvidencePicker? picker,
  AppealAttachments? attachments,
}) async {
  final router = GoRouter(
    initialLocation: '/appeal',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Text('the lobby')),
      GoRoute(path: '/appeal', builder: (_, _) => const AppealPage()),
      GoRoute(
        path: '/wallet/withdraw',
        builder: (_, _) => const Text('withdrawal form'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...switch (onSessionRead) {
          final onRead? => [
            authControllerProvider.overrideWith(() => _Session(user, onRead)),
            currentUserProvider.overrideWith(
              (ref) => ref.watch(authControllerProvider.future),
            ),
          ],
          null => [
            currentUserProvider.overrideWith((ref) => Future.value(user)),
          ],
        },
        appealStateProvider(_caseId).overrideWith(
          (ref) => error != null
              ? Future<AppealState>.error(error)
              : Future.value(state ?? _canAppeal()),
        ),
        // The fallback the page falls back to when no lock names a case — which
        // is exactly the state a WON appeal leaves the player in.
        myAppealProvider.overrideWith((ref) => Future.value(mine)),
        // The filed appeal's files; every filed state here is appeal 1600.
        appealAttachmentsProvider(
          1600,
        ).overrideWith((ref) => Future.value(attachments ?? _attachments())),
        ?switch (picker) {
          final fake? => appealEvidencePickerProvider.overrideWithValue(fake),
          null => null,
        },
        archivedCaseProvider(
          _caseId,
        ).overrideWith((ref) => Future.value(_original())),
        if (freshPanel != null)
          archivedCaseProvider(
            freshPanel.id,
          ).overrideWith((ref) => Future.value(freshPanel)),
        walletBalanceProvider.overrideWith(
          (ref) => Future.value(
            const WalletBalance(
              availableUsd: 69.5,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
        ),
        reputationProvider(user.id).overrideWith(
          (ref) => Future.value(
            const Reputation(score: 92, band: .excellent, trend: []),
          ),
        ),
        ?switch (repository) {
          final fake? => tribunalRepositoryProvider.overrideWithValue(fake),
          null => null,
        },
        ?switch (games) {
          final fake? => profileGamesRepositoryProvider.overrideWithValue(fake),
          null => null,
        },
        ?switch (saver) {
          final fake? => fileSaverProvider.overrideWithValue(fake.call),
          null => null,
        },
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// The kit renders a disabled [GoldButton] as a dimmed [Opacity] over a
/// [GestureDetector] with no handler; `onPressed` itself is private.
bool _isEnabled(WidgetTester tester, String label) {
  final gesture = tester.widget<GestureDetector>(
    find
        .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
        .first,
  );

  return gesture.onTap != null;
}

Future<void> _writeStatement(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pumpAndSettle();
}

Future<void> _tickConfirm(WidgetTester tester) =>
    _tap(tester, find.textContaining('this is the one appeal this case gets'));

void main() {
  const submit = 'Send to a fresh panel →';
  const longEnough =
      'The flagged games followed my prepared King’s Gambit lines exactly.';

  group('the form', () {
    testWidgets('is offered when the case can still be appealed', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      expect(find.text('Your appeal — case #1531'), findsOneWidget);
      expect(find.text(submit), findsOneWidget);
    });

    /// Both conditions, and the reason the button is waiting — never a disabled
    /// control with nothing said about it.
    testWidgets('stays disabled until the statement is long enough', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      expect(_isEnabled(tester, submit), isFalse);
      expect(
        find.text('Write at least a few sentences first.'),
        findsOneWidget,
      );

      await _writeStatement(tester, 'wasn’t me');

      expect(_isEnabled(tester, submit), isFalse);
    });

    testWidgets('stays disabled until the checkbox is ticked', (tester) async {
      await _pump(tester, user: _lockedUser());
      await _writeStatement(tester, longEnough);

      expect(_isEnabled(tester, submit), isFalse);
      expect(find.text('Confirm the checkbox to send.'), findsOneWidget);
    });

    testWidgets('sends once both conditions are met', (tester) async {
      await _pump(tester, user: _lockedUser());
      await _writeStatement(tester, longEnough);
      await _tickConfirm(tester);

      expect(_isEnabled(tester, submit), isTrue);
    });

    /// The minimum is a backend knob. A form demanding a different number than
    /// the server enforces refuses people for no stated reason.
    testWidgets('counts against the minimum the server sent', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _canAppeal().copyWith(minStatementChars: 120),
      );

      expect(find.textContaining('/ 120 characters minimum'), findsOneWidget);

      await _writeStatement(tester, longEnough);

      expect(_isEnabled(tester, submit), isFalse);
    });

    /// Which case, and how it was decided, on the one form that answers it —
    /// in the verdict's colour, like the mockup's chip.
    testWidgets('names the case it answers and how it was decided', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      final chip = find.text('Computer help in rated games · 4 of 5');

      expect(chip, findsOneWidget);
      expect(tester.widget<Text>(chip).style?.color, Palette.red);
    });

    /// Filing is the one thing on the page that cannot be taken back, and no
    /// test ever pressed the button.
    testWidgets('a tap files the statement against the case', (tester) async {
      final repository = _AppealingRepository();

      await _pump(tester, user: _lockedUser(), repository: repository);

      await tester.enterText(find.byKey(E2eKeys.appealStatement), longEnough);
      await tester.pumpAndSettle();
      await _tap(tester, find.byKey(E2eKeys.appealConfirm));
      await tester.ensureVisible(find.byKey(E2eKeys.appealSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(E2eKeys.appealSubmit));
      await tester.pumpAndSettle();

      expect(repository.filed, [(caseId: _caseId, statement: longEnough)]);
    });
  });

  /// Evidence files (EG-783): checked here by the server's rules, removable
  /// until the appeal goes, and sent one by one onto the filed appeal.
  group('the evidence files', () {
    Future<void> addFiles(WidgetTester tester) =>
        _tap(tester, find.byKey(E2eKeys.appealAttachFiles));

    testWidgets('are offered, with what may be attached and who sees them', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser());

      expect(find.text('Evidence — optional, but it helps'), findsOneWidget);
      expect(find.textContaining('Up to 5 files'), findsOneWidget);
      expect(find.textContaining('10 MB each at most'), findsOneWidget);
      expect(find.byKey(E2eKeys.appealAttachFiles), findsOneWidget);
      expect(find.textContaining('Text only'), findsNothing);
    });

    testWidgets('a picked file is listed with its size', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        picker: _Picker([
          [_picked('prep.pgn', size: 3 * 1024), _picked('board.png')],
        ]),
      );

      await addFiles(tester);

      expect(find.text('prep.pgn'), findsOneWidget);
      expect(find.text('3 KB'), findsOneWidget);
      expect(find.text('board.png'), findsOneWidget);
    });

    testWidgets('a file can be removed before the appeal is sent', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        picker: _Picker([
          [_picked('prep.pgn'), _picked('board.png')],
        ]),
      );

      await addFiles(tester);
      await _tap(tester, find.byTooltip('Remove prep.pgn'));

      expect(find.text('prep.pgn'), findsNothing);
      expect(find.text('board.png'), findsOneWidget);
    });

    testWidgets('a file over 10 MB is refused here and not listed', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        picker: _Picker([
          [_picked('stream.pdf', size: appealMaxFileBytes + 1)],
        ]),
      );

      await addFiles(tester);

      expect(
        find.text('“stream.pdf” is over 10 MB, so it was left out.'),
        findsOneWidget,
      );
      expect(find.text('stream.pdf'), findsNothing);
    });

    testWidgets('a kind the server refuses is refused here', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        picker: _Picker([
          [_picked('clip.mp4')],
        ]),
      );

      await addFiles(tester);

      expect(
        find.text(
          '“clip.mp4” isn’t an image, a PDF or a text file, so it was left out.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a sixth file is refused', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        picker: _Picker([
          [
            for (final n in [1, 2, 3, 4, 5, 6]) _picked('game$n.pgn'),
          ],
        ]),
      );

      await addFiles(tester);

      expect(find.text('game5.pgn'), findsOneWidget);
      expect(find.text('game6.pgn'), findsNothing);
      expect(
        find.text(
          'An appeal carries at most 5 files — “game6.pgn” was left out.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('go up onto the filed appeal, each with its own bar', (
      tester,
    ) async {
      final gate = Completer<void>();
      final repository = _AppealingRepository(gate: gate);

      await _pump(
        tester,
        user: _lockedUser(),
        repository: repository,
        picker: _Picker([
          [_picked('prep.pgn'), _picked('board.png')],
        ]),
      );

      await addFiles(tester);
      await _writeStatement(tester, longEnough);
      await _tickConfirm(tester);
      await tester.ensureVisible(find.byKey(E2eKeys.appealSubmit));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(E2eKeys.appealSubmit));
      await tester.pump();
      await tester.pump();

      // Mid-way through the first file: the form is still up, saying so.
      expect(find.text('Sending file 1 of 2…'), findsOneWidget);

      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator).first,
      );

      expect(bar.value, 0.5);
      expect(find.byTooltip('Remove prep.pgn'), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();

      expect(repository.filed, [(caseId: _caseId, statement: longEnough)]);
      expect(repository.uploaded, [
        (appealCaseId: 1600, name: 'prep.pgn', contentType: 'text/plain'),
        (appealCaseId: 1600, name: 'board.png', contentType: 'image/png'),
      ]);
    });

    testWidgets('a file that did not go up does not stop the others', (
      tester,
    ) async {
      final repository = _AppealingRepository(failing: {'board.png'});

      await _pump(
        tester,
        user: _lockedUser(),
        repository: repository,
        picker: _Picker([
          [_picked('board.png'), _picked('prep.pgn')],
        ]),
      );

      await addFiles(tester);
      await _writeStatement(tester, longEnough);
      await _tickConfirm(tester);
      await _tap(tester, find.byKey(E2eKeys.appealSubmit));

      expect(repository.uploaded.map((file) => file.name), ['prep.pgn']);

      // Kept for the review screen, which replaces this form, to name.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppealPage)),
      );

      expect(container.read(appealUploadFailuresProvider(1600)), ['board.png']);
    });
  });

  group('in review', () {
    testWidgets('shows the timeline with blind vote counts', (tester) async {
      await _pump(tester, user: _lockedUser(), state: _inReview());

      expect(find.text('Your appeal is in review'), findsOneWidget);
      expect(find.text('3 of 5 votes sealed'), findsOneWidget);
      // Blind: the counts, never who voted which way.
      expect(find.textContaining('NOT GUILTY'), findsNothing);
    });

    testWidgets('lists the files the appeal carries', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview(),
        attachments: _attachments([
          const AppealAttachment(
            id: 1,
            fileName: 'kings-gambit-prep.pgn',
            contentType: 'text/plain',
            sizeBytes: 4096,
          ),
          const AppealAttachment(
            id: 2,
            fileName: 'otb-result.pdf',
            contentType: 'application/pdf',
            sizeBytes: 3 * 1024 * 1024,
          ),
        ]),
      );

      expect(find.text('Your files'), findsOneWidget);
      expect(find.text('kings-gambit-prep.pgn'), findsOneWidget);
      expect(find.text('4 KB'), findsOneWidget);
      expect(find.text('otb-result.pdf'), findsOneWidget);
      expect(find.text('3.0 MB'), findsOneWidget);
      // Listed, never removable: what the panel has been given stays given.
      expect(find.byTooltip('Remove otb-result.pdf'), findsNothing);
    });

    testWidgets('names a file that did not go up with the appeal', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser(), state: _inReview());

      ProviderScope.containerOf(
        tester.element(find.byType(AppealPage)),
      ).read(appealUploadFailuresProvider(1600).notifier).record(['board.png']);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'These didn’t upload: board.png. Add them again while the appeal is open.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('an open appeal with room takes more files', (tester) async {
      final repository = _AppealingRepository();

      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview(),
        repository: repository,
        picker: _Picker([
          [_picked('late-find.png')],
        ]),
      );

      await _tap(tester, find.byKey(E2eKeys.appealAttachFiles));

      expect(repository.uploaded.single.name, 'late-find.png');
      expect(repository.uploaded.single.appealCaseId, 1600);
    });

    testWidgets('an escalated appeal offers no way to add files', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(appealStatus: TribunalCaseStatus.escalated),
      );

      expect(find.text('Your files'), findsOneWidget);
      expect(find.byKey(E2eKeys.appealAttachFiles), findsNothing);
    });

    /// The statement comes back from the server, so it survives a reload —
    /// and this pump is exactly that: a fresh container that filed nothing.
    testWidgets('quotes the statement the server holds', (tester) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(statement: longEnough),
      );

      expect(find.text('“$longEnough”'), findsOneWidget);
      expect(find.textContaining('mirrored back'), findsNothing);
    });

    testWidgets('lays out both outcomes and what each does with the money', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(clawedBack: 17),
      );

      expect(find.text('The two outcomes'), findsOneWidget);
      expect(
        find.textContaining(r'$17.00 back in your balance'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          r'the $17.00 the case took stays with your opponent',
        ),
        findsOneWidget,
      );
    });

    /// Nothing is frozen while the panel reads: what is the player's is
    /// withdrawable, and what the case took is already with the opponent.
    testWidgets('shows the money meanwhile, and freezes none of it', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(clawedBack: 17),
      );

      expect(find.text('Where your money is now'), findsOneWidget);
      expect(find.text(r'$69.50'), findsOneWidget);
      expect(find.text(r'$17.00'), findsOneWidget);
      expect(
        find.textContaining(RegExp('frozen', caseSensitive: false)),
        findsNothing,
      );
    });

    /// A split fresh panel hands the appeal to staff. The timeline used to keep
    /// saying the panel was voting and the decision was "expected by" a date
    /// that no longer applied.
    testWidgets('an escalated appeal says the panel split and staff decide', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _inReview().copyWith(appealStatus: TribunalCaseStatus.escalated),
      );

      expect(find.text('Panel split — sent to staff'), findsOneWidget);
      expect(find.text('Fresh panel is reviewing'), findsNothing);
      expect(find.text('staff are deciding now'), findsOneWidget);
      expect(find.textContaining('expected by'), findsNothing);
    });

    /// Filing flips `canAppeal` to false with ALREADY_APPEALED. Reading that as
    /// a refusal would answer "where is my appeal?" with "you may not appeal".
    testWidgets('a filed appeal outranks the refusal that filing caused', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser(), state: _inReview());

      expect(find.text('You can’t appeal this case'), findsNothing);
      expect(find.text(submit), findsNothing);
    });
  });

  group('the decision', () {
    testWidgets('an upheld appeal says what was restored', (tester) async {
      // No lock at all: winning removed it. The case id therefore cannot come
      // from the lock, and the server's "your latest appeal" is what keeps the
      // decision readable — which is the point of the whole route being
      // reachable after the lock is lifted.
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: _decided(Verdict.notGuilty),
      );

      expect(find.text('The panel agreed with you'), findsOneWidget);
      expect(find.textContaining('unlocked'), findsWidgets);
    });

    testWidgets('a rejected appeal says the verdict stands and is final', (
      tester,
    ) async {
      await _pump(tester, user: _lockedUser(), state: _decided(Verdict.guilty));

      expect(find.text('Your appeal was not upheld'), findsOneWidget);
      expect(find.textContaining('one appeal'), findsWidgets);
    });
  });

  group('an upheld appeal', () {
    AppealState upheld({DateTime? returnedAt}) => _decided(
      .notGuilty,
    ).copyWith(clawedBack: 17, clawbackReturnedAt: returnedAt);

    /// Five things changed, and each is said with its figure.
    testWidgets('lists everything it put right', (tester) async {
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: upheld(returnedAt: DateTime(2026, 6, 16, 9, 12)),
      );

      expect(find.text('Everything is restored'), findsOneWidget);
      expect(
        find.text('Your account is unlocked — you can play right now.'),
        findsOneWidget,
      );
      expect(
        find.textContaining(r'$17.00 is back in your balance'),
        findsOneWidget,
      );
      expect(find.textContaining('restored to 92 · Excellent'), findsOneWidget);
      expect(
        find.textContaining('marked “Overturned on appeal”'),
        findsOneWidget,
      );
      expect(find.textContaining('Your opponent was told'), findsOneWidget);
    });

    /// Until the platform has actually paid it back, it is not "back".
    testWidgets('says nothing is back before it is', (tester) async {
      await _pump(tester, user: _unlockedUser(), mine: upheld());

      expect(find.textContaining('back in your balance'), findsNothing);
    });

    /// The server lifted the lock; the session here still carries it until it
    /// is read again, and the gate at `/` would show the lockout once more.
    testWidgets('Back to the lobby re-reads the session, then opens it', (
      tester,
    ) async {
      var reads = 0;

      await _pump(
        tester,
        user: _unlockedUser(),
        mine: upheld(),
        onSessionRead: () => reads += 1,
      );

      expect(reads, 1);

      await _tap(tester, find.byKey(E2eKeys.appealBackToLobby));

      expect(reads, 2);
      expect(find.text('the lobby'), findsOneWidget);
    });

    testWidgets('the lobby action is a destination, never a "Back to" link', (
      tester,
    ) async {
      await _pump(tester, user: _unlockedUser(), mine: upheld());

      expect(find.textContaining('Back to'), findsNothing);
      expect(find.text('Go to the lobby →'), findsOneWidget);
    });
  });

  group('a rejected appeal', () {
    AppealState rejected() => _decided(.guilty).copyWith(clawedBack: 17);

    /// What stays, what went and for how long — with the figures, and with no
    /// deadline on the money that no rule on the server sets.
    testWidgets('says what is still yours, what went, and the term', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(lockedUntil: DateTime(2026, 7, 12)),
        state: rejected(),
      );

      expect(find.text('What happens now'), findsOneWidget);
      expect(find.textContaining(r'$69.50 — your deposits'), findsOneWidget);
      expect(
        find.textContaining(r'The $17.00 the case took went to your opponent'),
        findsOneWidget,
      );
      expect(
        find.textContaining('The lock runs until Jul 12, 2026'),
        findsOneWidget,
      );
      expect(find.textContaining('90 days'), findsNothing);
    });

    testWidgets('says a permanent lock is permanent', (tester) async {
      await _pump(tester, user: _lockedUser(), state: rejected());

      expect(find.textContaining('The lock is permanent.'), findsOneWidget);
    });

    testWidgets('Withdraw opens the withdrawal form', (tester) async {
      await _pump(tester, user: _lockedUser(), state: rejected());

      await _tap(tester, find.text(r'Withdraw $69.50 →'));

      expect(find.text('withdrawal form'), findsOneWidget);
    });

    /// "Export my games", not the mockup's "& data": there is no data export,
    /// and there is a PGN one — of every game in the player's own history.
    testWidgets('Export my games saves the whole history as PGN', (
      tester,
    ) async {
      final games = _HistoryRepository();
      final saver = _RecordingSaver();

      await _pump(
        tester,
        user: _lockedUser(),
        state: rejected(),
        games: games,
        saver: saver,
      );

      await _tap(tester, find.text('Export my games'));

      expect(games.exported, ['g-1', 'g-2']);
      expect(saver.filename, startsWith('playinchess-winged004-'));
    });

    testWidgets('offers a way to reach support', (tester) async {
      await _pump(tester, user: _lockedUser(), state: rejected());

      expect(find.text('Contact support'), findsOneWidget);
    });
  });

  group('the fresh panel', () {
    /// The chip said "Confirmed 4 of 5" either way — on an appeal that WON,
    /// "confirmed" reads as the verdict being confirmed.
    testWidgets('an upheld appeal reads Not guilty, in green', (tester) async {
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: _decided(Verdict.notGuilty),
        freshPanel: _freshPanel(verdict: .notGuilty, agree: 4, total: 5),
      );

      final chip = find.text('Not guilty · 4 of 5');

      expect(chip, findsOneWidget);
      expect(tester.widget<Text>(chip).style?.color, Palette.green);
      expect(find.textContaining('Confirmed'), findsNothing);
    });

    testWidgets('a rejected appeal reads Verdict stands, in red', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _lockedUser(),
        state: _decided(Verdict.guilty),
        freshPanel: _freshPanel(verdict: .guilty, agree: 5, total: 5),
      );

      final chip = find.text('Verdict stands · 5 of 5');

      expect(chip, findsOneWidget);
      expect(tester.widget<Text>(chip).style?.color, Palette.red);
    });

    testWidgets('a reviewer who stood aside reads as abstained', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _unlockedUser(),
        mine: _decided(Verdict.notGuilty),
        freshPanel: _freshPanel(
          verdict: .notGuilty,
          agree: 4,
          total: 5,
          panel: const [
            TribunalPanelist(
              nickname: 'endgame_owl',
              accuracyPct: 88,
              vote: .abstain,
              rationale: 'I played the appellant in a club match.',
            ),
          ],
        ),
      );

      expect(find.text('ABSTAINED'), findsOneWidget);
      expect(find.text('NOT GUILTY'), findsNothing);
    });
  });

  group('when there is nothing to appeal', () {
    for (final (reason, fragment) in const [
      (AppealBlockReason.notResolved, 'hasn’t decided yet'),
      (AppealBlockReason.notGuiltyVerdict, 'cleared you'),
      (AppealBlockReason.windowClosed, 'window on this case has closed'),
      (AppealBlockReason.alreadyAppealed, 'already been appealed'),
      (AppealBlockReason.isAnAppeal, 'is itself an appeal'),
      (AppealBlockReason.notTheAccused, 'isn’t yours'),
    ]) {
      testWidgets('$reason is explained rather than shown as a form', (
        tester,
      ) async {
        await _pump(tester, user: _lockedUser(), state: _blocked(reason));

        expect(find.text(submit), findsNothing);
        expect(find.textContaining(fragment), findsOneWidget);
      });
    }

    /// An unlocked visitor with no filed appeal has no case to point at. The
    /// page says so rather than guessing at one.
    testWidgets('no lock and no filed appeal degrades honestly', (
      tester,
    ) async {
      await _pump(tester, user: _unlockedUser());

      expect(find.text('There’s no case to appeal'), findsOneWidget);
    });

    testWidgets('a lock with no case id degrades honestly', (tester) async {
      await _pump(tester, user: _lockedUser(caseId: null));

      expect(find.text('There’s no case to appeal'), findsOneWidget);
    });

    /// The shell still renders: somebody whose appeal will not load must still
    /// be told something.
    testWidgets('a failed load still renders the page', (tester) async {
      await _pump(tester, user: _lockedUser(), error: Exception('boom'));

      expect(find.text('Couldn’t load your appeal.'), findsOneWidget);
    });
  });
}
