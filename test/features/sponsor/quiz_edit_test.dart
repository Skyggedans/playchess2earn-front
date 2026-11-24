import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/quiz_edit_dialog.dart';

import 'sponsor_fakes.dart';

/// Phase 5, the brand's half: writing the one piece of sponsor copy that
/// reaches a player with money attached.
///
/// Which is why saving is not publishing. The editor has to say that a person
/// reads it first, has to offer sending for review as its own act, and has to
/// stop being an editor at all once it is with a reviewer — otherwise a brand
/// edits the text under the person reading it.
void main() {
  testWidgets('a mission with no quiz yet opens a blank editor, not an error', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .draft,
        isEditable: true,
      );

    await _pump(tester, repository);

    expect(find.text('Brand quiz'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);
    // One empty question to start from, rather than an empty screen.
    expect(find.text('Question 1'), findsOneWidget);
  });

  testWidgets('the editor says a person reads it and that edits reset that', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .draft,
        isEditable: true,
      );

    await _pump(tester, repository);

    expect(
      find.textContaining('only after someone on our team has read it'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Every edit sends it back for review'),
      findsOneWidget,
    );
  });

  testWidgets('saving sends the wording and the answer key', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .draft,
        title: 'About Nordwing',
        passScore: 1,
        isEditable: true,
        questions: [
          SponsorQuizQuestion(
            prompt: 'Where does Nordwing fly?',
            options: ['Nowhere', 'Scandinavia'],
            correctIndex: 1,
          ),
        ],
      );

    await _pump(tester, repository);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.savedQuizzes, hasLength(1));

    final saved = repository.savedQuizzes.single;

    expect(saved.title, 'About Nordwing');
    // The key travels to the server and only to the server.
    expect(saved.questions.single.correctIndex, 1);
    // Saving alone does not put it in anybody's queue.
    expect(repository.submittedQuizzes, isEmpty);
  });

  testWidgets('sending for review saves first, then submits', (tester) async {
    // Two calls, in that order: submitting stale text would put one thing in
    // front of a reviewer and serve another.
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .draft,
        title: 'About Nordwing',
        isEditable: true,
        questions: [
          SponsorQuizQuestion(
            prompt: 'Where does Nordwing fly?',
            options: ['Nowhere', 'Scandinavia'],
            correctIndex: 1,
          ),
        ],
      );

    await _pump(tester, repository);

    await tester.tap(find.text('Send for review'));
    await tester.pumpAndSettle();

    expect(repository.savedQuizzes, hasLength(1));
    expect(repository.submittedQuizzes, [10]);
  });

  testWidgets('an incomplete question is refused before anything is sent', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .draft,
        title: 'About Nordwing',
        isEditable: true,
        questions: [
          SponsorQuizQuestion(prompt: '', options: ['', '']),
        ],
      );

    await _pump(tester, repository);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('needs its wording and two options'),
      findsOneWidget,
    );
    expect(repository.savedQuizzes, isEmpty);
  });

  testWidgets('a quiz with a reviewer cannot be edited or resent', (
    tester,
  ) async {
    // Editing under the person reading it is exactly what approval-of-this-text
    // has to rule out.
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .pendingReview,
        title: 'About Nordwing',
        questions: [
          SponsorQuizQuestion(
            prompt: 'Where does Nordwing fly?',
            options: ['Nowhere', 'Scandinavia'],
            correctIndex: 1,
          ),
        ],
      );

    await _pump(tester, repository);

    expect(find.text('In review'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    expect(find.text('Send for review'), findsNothing);
    expect(find.text('Add a question'), findsNothing);
  });

  testWidgets('a quiz sent back shows why', (tester) async {
    final repository = FakeSponsorRepository()
      ..nextQuiz = const SponsorQuiz(
        missionId: 10,
        status: .rejected,
        title: 'About Nordwing',
        isEditable: true,
        reviewNote: 'The second question is about a competitor.',
      );

    await _pump(tester, repository);

    expect(find.text('Sent back'), findsOneWidget);
    expect(find.textContaining('about a competitor'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showQuizEditDialog(
                    context,
                    slug: 'nordwing',
                    missionId: 10,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}
