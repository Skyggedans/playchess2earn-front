import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/presentation/pages/kyc_verification_page.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

import '../../support/fake_support_chat.dart';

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
  String? fileName,
}) => KycDocument(
  kind: kind,
  status: status,
  uploadedAt: DateTime(2026, 6, 13, 13, 58),
  rejectionReason: rejectionReason,
  fileName: fileName,
);

const _network = WalletNetworkInfo(
  network: .eth,
  supportedTokens: [.usdt],
  confirmationsRequired: 3,
  withdrawalFeeUsd: 1,
  minWithdrawalUsd: 5,
  dailyWithdrawalLimitUsd: 1000,
  explorerTxUrl: '',
);

WalletWithdrawalQuote _quote({double? used, double? allowance, double? left}) =>
    WalletWithdrawalQuote(
      network: .eth,
      areWithdrawalsEnabled: true,
      feeUsd: 1,
      minAmountUsd: 5,
      dailyLimitUsd: 1000,
      dailyRemainingUsd: 1000,
      availableUsd: 900,
      maxAmountUsd: 900,
      isValid: true,
      unverifiedAllowanceUsd: allowance,
      unverifiedUsedUsd: used,
      unverifiedRemainingUsd: left,
    );

WalletWithdrawal _withdrawal({
  int id = 7,
  WalletWithdrawalStatus status = .awaitingKyc,
  double amount = 80,
  DateTime? kycReleasedAt,
  DateTime? createdAt,
}) => WalletWithdrawal(
  id: id,
  network: .eth,
  token: .usdt,
  toAddress: '0xabc',
  amount: amount,
  feeUsd: 1,
  totalChargeUsd: amount,
  netAmount: amount - 1,
  feeMode: .deducted,
  status: status,
  kycReleasedAt: kycReleasedAt,
  createdAt: createdAt ?? DateTime(2026, 6, 13, 12),
);

final _meter = _quote(used: 420, allowance: 500, left: 80);

Future<void> _pump(
  WidgetTester tester,
  KycStanding standing, {
  List<WalletNetworkInfo> networks = const [_network],
  WalletWithdrawalQuote? quote,
  List<WalletWithdrawal> withdrawals = const [],
  bool areWithdrawalsReadable = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const KycVerificationPage()),
      GoRoute(path: '/wallet/withdraw', builder: (_, _) => const Text('FORM')),
      GoRoute(
        path: '/wallet/withdraw/:id',
        builder: (_, state) => Text('STATUS ${state.pathParameters['id']}'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      // A fresh scope per pump: a second pumpWidget would keep the overrides.
      key: UniqueKey(),
      overrides: [
        kycStandingProvider.overrideWith((ref) async => standing),
        supportChatBridgeProvider.overrideWithValue(_chat),
        walletNetworksProvider.overrideWith((ref) async => networks),
        walletWithdrawalQuoteProvider.overrideWith(
          (ref, network, {amount}) async => quote ?? _quote(),
        ),
        walletWithdrawalsProvider.overrideWith(
          (ref) async => areWithdrawalsReadable
              ? withdrawals
              : throw Exception('unreadable'),
        ),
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

late FakeSupportChat _chat;

void main() {
  setUp(() => _chat = FakeSupportChat());

  testWidgets('an account that never submitted is offered the check', (
    tester,
  ) async {
    await _pump(tester, _standing);

    expect(find.text('One-time identity check'), findsOneWidget);
    expect(find.text('Identity document'), findsOneWidget);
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
      find.text('Add both photos to send them for review.'),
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

    expect(find.text('Add both photos to send them for review.'), findsNothing);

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
    expect(find.text('Retake'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    // And a way to fix it, on the same screen.
    expect(find.text('Upload a new photo'), findsOneWidget);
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

  testWidgets('the gate shows how much was withdrawn without verification and '
      'the allowance', (tester) async {
    await _pump(tester, _standing, quote: _meter);

    expect(
      find.textContaining("You've withdrawn \$420 of the \$500"),
      findsOneWidget,
    );
    expect(find.text('\$420 withdrawn without verification'), findsOneWidget);
    expect(find.text('\$500 allowance'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      find.text(
        'Stored privately. Only PlayInChess staff can open it, and the photos '
        'are deleted no later than 30 days after the decision.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('with no allowance in force the gate draws no meter', (
    tester,
  ) async {
    await _pump(tester, _standing, quote: _quote());

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('withdrawn without verification'), findsNothing);
    expect(find.textContaining('without it'), findsNothing);
    expect(find.text('One-time identity check'), findsOneWidget);

    await _pump(tester, _standing, networks: const [], quote: _meter);

    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('the default zero allowance draws no meter and no allowance '
      'sentence (EG-843)', (tester) async {
    await _pump(
      tester,
      _standing,
      quote: _quote(used: 0, allowance: 0, left: 0),
    );

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('withdrawn without verification'), findsNothing);
    expect(find.textContaining('without it'), findsNothing);
    expect(find.text('One-time identity check'), findsOneWidget);
  });

  testWidgets('a waiting withdrawal is named on the gate', (tester) async {
    await _pump(tester, _standing, quote: _meter, withdrawals: [_withdrawal()]);

    expect(
      find.text(
        'Your \$80 withdrawal is reserved on your balance and waits for this '
        "check. It goes out by itself once you're verified.",
      ),
      findsOneWidget,
    );

    await _pump(tester, _standing, quote: _meter);

    expect(find.textContaining('is waiting for this check'), findsNothing);
  });

  testWidgets('withdrawing the remainder without verification opens the form', (
    tester,
  ) async {
    await _pump(tester, _standing, quote: _meter);

    await tester.tap(find.text('Withdraw \$80 without it'));
    await tester.pumpAndSettle();

    expect(find.text('FORM'), findsOneWidget);

    await _pump(
      tester,
      _standing,
      quote: _quote(used: 500, allowance: 500, left: 0),
    );

    expect(find.textContaining('without it'), findsNothing);
  });

  testWidgets("a submission in review shows each photo's name and upload time "
      'and the review time', (tester) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .inReview,
        documents: [
          _document(.idDocument, fileName: 'passport-front.jpg'),
          _document(.selfie),
        ],
      ),
    );

    expect(find.text('In review · ≈ 2 h'), findsOneWidget);
    expect(find.byKey(E2eKeys.kycStatusBadge), findsOneWidget);
    expect(find.text('passport-front.jpg'), findsOneWidget);
    // No file name known: the kind's own name stands in.
    expect(find.text('Selfie'), findsOneWidget);
    expect(find.text('uploaded Jun 13, 13:58'), findsNWidgets(2));
  });

  testWidgets('the automatic-release sentence shows only while a withdrawal '
      'waits', (tester) async {
    final inReview = _standing.copyWith(
      status: .inReview,
      documents: [_document(.idDocument), _document(.selfie)],
    );

    const sentence =
        "Your withdrawal stays in the queue and goes out by itself as soon as "
        "you're approved.";

    await _pump(tester, inReview, withdrawals: [_withdrawal()]);

    expect(find.text(sentence), findsOneWidget);

    await _pump(tester, inReview);

    expect(find.text(sentence), findsNothing);
  });

  testWidgets('an approval offers to continue the released withdrawal', (
    tester,
  ) async {
    final approved = _standing.copyWith(
      status: .approved,
      isVerified: true,
      documents: [
        _document(.idDocument, status: .accepted, fileName: 'id.jpg'),
        _document(.selfie, status: .accepted),
      ],
    );

    await _pump(
      tester,
      approved,
      withdrawals: [
        _withdrawal(id: 9, status: .completed, kycReleasedAt: DateTime(2026)),
        _withdrawal(
          id: 5,
          status: .requested,
          kycReleasedAt: DateTime(2026, 6, 13),
          createdAt: DateTime(2026, 6, 12),
        ),
        _withdrawal(
          id: 6,
          status: .requested,
          kycReleasedAt: DateTime(2026, 6, 14),
          createdAt: DateTime(2026, 6, 13),
        ),
        _withdrawal(id: 8, status: .requested),
      ],
    );

    expect(find.text('id.jpg'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.kycContinueWithdrawal));
    await tester.pumpAndSettle();

    expect(find.text('STATUS 6'), findsOneWidget);
  });

  testWidgets('an approval with no waiting withdrawal opens the form', (
    tester,
  ) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .approved,
        isVerified: true,
        documents: [
          _document(.idDocument, status: .accepted),
          _document(.selfie, status: .accepted),
        ],
      ),
      withdrawals: [_withdrawal(id: 9, status: .completed)],
    );

    await tester.tap(find.text('Continue withdrawal'));
    await tester.pumpAndSettle();

    expect(find.text('FORM'), findsOneWidget);
  });

  testWidgets('a rejection lets only the rejected photo be taken again', (
    tester,
  ) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .rejected,
        documents: [
          _document(.idDocument, status: .rejected, rejectionReason: 'Blur.'),
          _document(.selfie, status: .accepted),
        ],
      ),
    );

    expect(find.byKey(E2eKeys.kycUpload('idDocument')), findsOneWidget);
    expect(find.byKey(E2eKeys.kycUpload('selfie')), findsNothing);
    expect(find.text('Replace'), findsNothing);
    expect(find.text('Retake'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.textContaining('1 in 5'), findsNothing);
  });

  testWidgets('a rejection names the withdrawal waiting for the retake', (
    tester,
  ) async {
    final rejected = _standing.copyWith(
      status: .rejected,
      documents: [
        _document(.idDocument, status: .rejected, rejectionReason: 'Blur.'),
        _document(.selfie, status: .accepted),
      ],
    );

    await _pump(tester, rejected, quote: _meter, withdrawals: [_withdrawal()]);

    expect(
      find.text(
        'Your \$80 withdrawal is reserved on your balance and waits for this '
        "check. It goes out by itself once you're verified.",
      ),
      findsOneWidget,
    );

    await _pump(tester, rejected, quote: _meter);

    expect(find.textContaining('is waiting for this check'), findsNothing);
  });

  testWidgets('a rejection offers support', (tester) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .rejected,
        documents: [
          _document(.idDocument, status: .rejected, rejectionReason: 'Blur.'),
          _document(.selfie, status: .accepted),
        ],
      ),
    );

    expect(find.byKey(E2eKeys.kycTalkToSupport), findsOneWidget);
    expect(find.text('Talk to support'), findsOneWidget);

    await tester.ensureVisible(find.byKey(E2eKeys.kycTalkToSupport));
    await tester.tap(find.byKey(E2eKeys.kycTalkToSupport));
    await tester.pump();

    expect(_chat.opened, ['Identity check']);
  });

  testWidgets('a draft after a retake keeps the accepted photo fixed', (
    tester,
  ) async {
    await _pump(
      tester,
      _standing.copyWith(
        status: .draft,
        canSubmit: true,
        documents: [
          _document(.idDocument),
          _document(.selfie, status: .accepted),
        ],
      ),
    );

    expect(find.text('Accepted'), findsOneWidget);
    expect(find.byKey(E2eKeys.kycUpload('selfie')), findsNothing);
    expect(find.byKey(E2eKeys.kycUpload('idDocument')), findsOneWidget);
    expect(find.text('Replace'), findsOneWidget);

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

  testWidgets("the page's controls carry their e2e keys", (tester) async {
    await _pump(tester, _standing);

    expect(find.byKey(E2eKeys.kycUpload('idDocument')), findsOneWidget);
    expect(find.byKey(E2eKeys.kycUpload('selfie')), findsOneWidget);
    expect(find.byKey(E2eKeys.kycSubmit), findsOneWidget);

    await _pump(
      tester,
      _standing.copyWith(
        status: .inReview,
        documents: [_document(.idDocument), _document(.selfie)],
      ),
    );

    expect(find.byKey(E2eKeys.kycStatusBadge), findsOneWidget);
    expect(find.byKey(E2eKeys.kycDocumentRow('idDocument')), findsOneWidget);
    expect(find.byKey(E2eKeys.kycDocumentRow('selfie')), findsOneWidget);
  });

  testWidgets('with withdrawals switched off the gate draws no meter', (
    tester,
  ) async {
    await _pump(
      tester,
      _standing,
      quote: _meter.copyWith(areWithdrawalsEnabled: false),
    );

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.textContaining('without it'), findsNothing);
  });

  testWidgets(
    'continue withdrawal falls back to the form when the withdrawals cannot '
    'be read',
    (tester) async {
      await _pump(
        tester,
        _standing.copyWith(
          status: .approved,
          isVerified: true,
          documents: [
            _document(.idDocument, status: .accepted),
            _document(.selfie, status: .accepted),
          ],
        ),
        areWithdrawalsReadable: false,
      );

      await tester.tap(find.byKey(E2eKeys.kycContinueWithdrawal));
      await tester.pumpAndSettle();

      expect(find.text('FORM'), findsOneWidget);
    },
  );
}
