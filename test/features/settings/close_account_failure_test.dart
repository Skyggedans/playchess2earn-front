import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/dialogs/close_account_dialog.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Refuses the deletion, and nothing else — anything the dialog touches beyond
/// `delete()` is a miswiring, and [noSuchMethod] says so.
class _RefusingUserRepository implements UserRepository {
  var deletes = 0;

  @override
  Future<void> delete() async {
    deletes += 1;

    throw Exception('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

void main() {
  testWidgets('a refused account closure is reported inside the dialog', (
    tester,
  ) async {
    // try/finally with no catch: the failed DELETE only stopped the spinner.
    // No message, no second chance, and the account still open.
    final repository = _RefusingUserRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [userUserRepositoryProvider.overrideWithValue(repository)],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: const Scaffold(body: CloseAccountDialog()),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Close account'));
    await tester.pumpAndSettle();

    expect(repository.deletes, 1);
    expect(
      find.text('We could not close the account — please try again'),
      findsOneWidget,
    );
    // Still open, still offering the button: the point of saying so is that
    // there is something the person can do next.
    expect(find.byType(CloseAccountDialog), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
