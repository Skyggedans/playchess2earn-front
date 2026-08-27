import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/presentation/pages/kyc_verification_page.dart';

const _standing = KycStanding(
  status: .notStarted,
  isVerified: false,
  reviewEtaHours: 2,
  canSubmit: false,
  maxDocumentBytes: 4194304,
  acceptedContentTypes: ['image/jpeg', 'image/png', 'image/webp'],
);

KycDocument _document(
  KycDocumentKind kind, {
  KycDocumentStatus status = .uploaded,
  String? rejectionReason,
}) => KycDocument(
  kind: kind,
  status: status,
  uploadedAt: DateTime(2026, 6, 13, 13, 58),
  rejectionReason: rejectionReason,
);

Future<void> _pump(WidgetTester tester, KycStanding standing) async {
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [kycStandingProvider.overrideWith((ref) async => standing)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const KycVerificationPage(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an account that never submitted is offered the check', (
    tester,
  ) async {
    await _pump(tester, _standing);

    expect(find.text('One-time identity check'), findsOneWidget);
    expect(find.text('Government ID'), findsOneWidget);
    expect(find.text('Selfie'), findsOneWidget);
    expect(find.text('Not uploaded yet'), findsNWidgets(2));
  });

  testWidgets('one photo is not enough to submit', (tester) async {
    // The server refuses a half-submission; saying so here saves the round trip
    // and the refusal.
    await _pump(
      tester,
      _standing.copyWith(status: .draft, documents: [_document(.selfie)]),
    );

    expect(
      find.text('Both photos are needed before this can be reviewed.'),
      findsOneWidget,
    );

    final dimmed = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text('Submit for review'),
            matching: find.byType(Opacity),
          )
          .first,
    );

    expect(dimmed.opacity, lessThan(1));
  });

  testWidgets('both photos unlock the button', (tester) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .draft,
        canSubmit: true,
        documents: [_document(.idDocument), _document(.selfie)],
      ),
    );

    expect(
      find.text('Both photos are needed before this can be reviewed.'),
      findsNothing,
    );

    final dimmed = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text('Submit for review'),
            matching: find.byType(Opacity),
          )
          .first,
    );

    expect(dimmed.opacity, 1);
  });

  testWidgets('a submission in review says so and offers no upload', (
    tester,
  ) async {
    // Swapping the photographs while somebody is looking at them is exactly
    // what the server refuses, so the screen does not offer it.
    await _pump(
      tester,
      _standing.copyWith(
        status: .inReview,
        submittedAt: DateTime(2026, 6, 13, 14),
        documents: [_document(.idDocument), _document(.selfie)],
      ),
    );

    expect(find.text('Documents received'), findsOneWidget);
    expect(find.text('In review'), findsWidgets);
    expect(find.text('Upload photo'), findsNothing);
    expect(find.text('Replace'), findsNothing);
  });

  testWidgets('an approval says the cap is gone', (tester) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .approved,
        isVerified: true,
        decidedAt: DateTime(2026, 6, 13, 16),
        documents: [
          _document(.idDocument, status: .accepted),
          _document(.selfie, status: .accepted),
        ],
      ),
    );

    expect(find.text("You're verified"), findsOneWidget);
    expect(find.text('Accepted'), findsNWidgets(2));
  });

  testWidgets('a refusal names the document and the reason', (tester) async {
    // A rejection that does not say why produces a re-upload of the same photo.
    await _pump(
      tester,
      _standing.copyWith(
        status: .rejected,
        decidedAt: DateTime(2026, 6, 13, 16),
        documents: [
          _document(
            .idDocument,
            status: .rejected,
            rejectionReason: 'The bottom corners are cropped.',
          ),
          _document(.selfie, status: .accepted),
        ],
      ),
    );

    expect(find.text("One of your documents didn't pass"), findsOneWidget);
    expect(find.text('The bottom corners are cropped.'), findsOneWidget);
    expect(find.text('Needs another photo'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    // And a way to fix it, on the same screen.
    expect(find.text('Replace'), findsNWidgets(2));
    expect(find.text('For the retake'), findsOneWidget);
  });

  testWidgets('the reviewer note reaches the person it is about', (
    tester,
  ) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .rejected,
        decidedAt: DateTime(2026, 6, 13, 16),
        decisionNote: 'Send a photo of the page with the number on it.',
        documents: [
          _document(
            .idDocument,
            status: .rejected,
            rejectionReason: 'Blurred.',
          ),
          _document(.selfie, status: .accepted),
        ],
      ),
    );

    expect(
      find.text('Send a photo of the page with the number on it.'),
      findsOneWidget,
    );
  });
}
