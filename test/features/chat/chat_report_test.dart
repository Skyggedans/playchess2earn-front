import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_report_repository.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/report_chat_message_use_case.dart';
import 'package:playchess2earn/src/features/chat/presentation/dialogs/report_message_dialog.dart';

/// A report opens a Tribunal case against a person, so the dialog shows what is
/// being sent and sends it exactly once.
class _RecordingRepository implements ChatReportRepository {
  final calls = <(String, String?)>[];

  @override
  Future<void> report({required String messageId, String? reason}) async {
    calls.add((messageId, reason));
  }
}

void main() {
  ChatMessage message() => const ChatMessage(
    id: 'm-1',
    type: .tournament,
    content: 'you play like a rock',
  );

  Future<_RecordingRepository> openDialog(WidgetTester tester) async {
    final repository = _RecordingRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportChatMessageUseCaseProvider.overrideWithValue(
            ReportChatMessageUseCase(repository: repository),
          ),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () =>
                      showReportMessageDialog(context, message: message()),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    return repository;
  }

  testWidgets('the dialog shows the message being reported', (tester) async {
    // Clicking the flag beside the wrong line is easy; the quote is what makes
    // that recoverable before a case is opened.
    await openDialog(tester);

    expect(find.text('you play like a rock'), findsOneWidget);
  });

  testWidgets('confirming sends the report once and closes', (tester) async {
    final repository = await openDialog(tester);

    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();

    expect(repository.calls, hasLength(1));
    expect(repository.calls.single.$1, 'm-1');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('an empty reason is sent as no reason at all', (tester) async {
    // "" is not a reason; the panel should see an absent field, not a blank one.
    final repository = await openDialog(tester);

    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();

    expect(repository.calls.single.$2, isNull);
  });

  testWidgets('a typed reason travels with the report', (tester) async {
    final repository = await openDialog(tester);

    await tester.enterText(find.byType(TextFormField), 'insults');
    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();

    expect(repository.calls.single.$2, 'insults');
  });

  testWidgets('backing out reports nothing', (tester) async {
    final repository = await openDialog(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.calls, isEmpty);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
