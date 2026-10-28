import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_consents_block.dart';

import 'sponsor_fakes.dart';

/// Who a brand may name, as the brand reads it in its cabinet.
///
/// The server drops a withdrawn row instead of marking it, so the list is
/// exactly who agrees right now; the block only groups it by what they agreed
/// to and never invents a heading for a purpose it cannot name.
void main() {
  testWidgets('people are grouped under what they agreed to', (tester) async {
    await _pump(
      tester,
      FakeSponsorRepository()
        ..nextBrandConsents = [
          _consent(1, 'ana', 'WINNER_BADGE'),
          _consent(2, 'boris', 'NAME_IN_MEDIA'),
          _consent(3, 'cleo', 'NEWSLETTER'),
          _consent(4, 'dmitri', 'WINNER_BADGE'),
        ],
    );

    expect(find.byKey(E2eKeys.brandConsents), findsOneWidget);
    expect(find.text('Who you may name'), findsOneWidget);
    expect(find.text('Newsletter'), findsOneWidget);
    expect(find.text('Winner badge'), findsOneWidget);
    expect(find.text('Name in media'), findsOneWidget);
    expect(find.text('ana · since Oct 3, 2020'), findsOneWidget);
    expect(find.text('dmitri · since Oct 3, 2020'), findsOneWidget);
    expect(find.text('boris · since Oct 3, 2020'), findsOneWidget);
    expect(find.text('cleo · since Oct 3, 2020'), findsOneWidget);

    // Winner badge people sit under the Winner badge heading, in list order.
    final heading = tester.getTopLeft(find.text('Winner badge')).dy;
    final media = tester.getTopLeft(find.text('Name in media')).dy;
    final ana = tester.getTopLeft(find.textContaining('ana ·')).dy;
    final boris = tester.getTopLeft(find.textContaining('boris ·')).dy;

    expect(ana, greaterThan(heading));
    expect(boris, greaterThan(media));
    expect(
      tester.getTopLeft(find.textContaining('dmitri ·')).dy,
      greaterThan(ana),
    );
  });

  testWidgets('a purpose nobody agreed to has no heading', (tester) async {
    await _pump(
      tester,
      FakeSponsorRepository()
        ..nextBrandConsents = [_consent(1, 'ana', 'WINNER_BADGE')],
    );

    expect(find.text('Winner badge'), findsOneWidget);
    expect(find.text('Newsletter'), findsNothing);
    expect(find.text('Name in media'), findsNothing);
  });

  testWidgets('a purpose this build does not know is not listed', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeSponsorRepository()
        ..nextBrandConsents = [
          _consent(1, 'ana', 'WINNER_BADGE'),
          _consent(2, 'zed', 'SOMETHING_NEW'),
        ],
    );

    expect(find.textContaining('ana ·'), findsOneWidget);
    expect(find.textContaining('zed'), findsNothing);
  });

  testWidgets('nobody yet says when winners are asked', (tester) async {
    await _pump(tester, FakeSponsorRepository());

    expect(find.text('Who you may name'), findsOneWidget);
    expect(
      find.text('Nobody yet. Winners are asked after each event ends.'),
      findsOneWidget,
    );
    expect(find.text('Newsletter'), findsNothing);
  });

  testWidgets('a backend that is down says so rather than vanishing', (
    tester,
  ) async {
    // A 403 is an answer — this viewer may not read it — and hiding the block
    // is right. A 500 is not: the brand is left looking at a cabinet with no
    // consents section at all and no way to tell that from "nobody yet".
    await _pump(
      tester,
      FakeSponsorRepository()
        ..failWith = DioException(
          requestOptions: RequestOptions(),
          response: Response(requestOptions: RequestOptions(), statusCode: 500),
        ),
    );

    expect(find.byKey(E2eKeys.brandConsents), findsOneWidget);
    expect(find.text(t.sponsor.brand.consents.loadFailed), findsOneWidget);
  });

  testWidgets('a role the server refuses sees no block at all', (tester) async {
    await _pump(
      tester,
      FakeSponsorRepository()
        ..failWith = DioException(
          requestOptions: RequestOptions(),
          response: Response(requestOptions: RequestOptions(), statusCode: 403),
        ),
    );

    expect(find.byKey(E2eKeys.brandConsents), findsNothing);
    expect(find.text('Who you may name'), findsNothing);
  });
}

SponsorConsent _consent(int id, String nickname, String purpose) =>
    SponsorConsent(
      id: id,
      purpose: purpose,
      nickname: nickname,
      grantedAt: DateTime(2020, 10, 3),
    );

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(700, 1600);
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
          home: const Scaffold(
            body: SingleChildScrollView(
              child: BrandConsentsBlock(slug: 'nordwing'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
