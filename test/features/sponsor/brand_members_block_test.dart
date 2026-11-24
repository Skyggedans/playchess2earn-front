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
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_members_block.dart';

import 'sponsor_fakes.dart';

const _owner = BrandMember(
  userId: 1,
  nickname: 'm.lindqvist',
  role: .owner,
  isBilling: true,
);
const _manager = BrandMember(
  userId: 2,
  nickname: 'k.holm',
  role: .manager,
  isBilling: false,
);
const _finance = BrandMember(
  userId: 3,
  nickname: 'a.berg',
  role: .finance,
  isBilling: false,
);
const _analyst = BrandMember(
  userId: 4,
  nickname: 's.ek',
  role: .analyst,
  isBilling: false,
);

const _billingTip = 'Only an Owner or a Finance member can hold the budget';

FakeSponsorRepository _team({SponsorRole myRole = .owner}) =>
    FakeSponsorRepository()
      ..nextBrand = brandFixture(
        myRole: myRole,
        members: const [_owner, _manager, _finance, _analyst],
      );

/// The block under the brand the page would watch, so a team change that
/// replaces the brand redraws it.
Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(1000, 1600);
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: Consumer(
                builder: (context, ref, _) {
                  final brand = ref.watch(brandProvider('nordwing')).value;

                  return brand == null
                      ? const SizedBox.shrink()
                      : BrandMembersBlock(brand: brand);
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _openMenu(WidgetTester tester, String nickname) async {
  await tester.tap(find.byKey(E2eKeys.brandMemberMenu(nickname)));
  await tester.pumpAndSettle();
}

bool _isEnabled(WidgetTester tester, Key key) =>
    tester.widget<MenuItemButton>(find.byKey(key)).onPressed != null;

DioException _refusal(int status, String message) => DioException(
  requestOptions: RequestOptions(),
  response: Response(
    requestOptions: RequestOptions(),
    statusCode: status,
    data: {'message': message},
  ),
);

void main() {
  testWidgets('an owner sees Add member and a menu on every row', (
    tester,
  ) async {
    await _pump(tester, _team());

    expect(find.byKey(E2eKeys.brandTeamAdd), findsOneWidget);
    expect(find.text('Add member'), findsOneWidget);

    for (final nickname in ['m.lindqvist', 'k.holm', 'a.berg', 's.ek']) {
      expect(find.byKey(E2eKeys.brandMemberRow(nickname)), findsOneWidget);
      expect(find.byKey(E2eKeys.brandMemberMenu(nickname)), findsOneWidget);
    }
  });

  testWidgets('an analyst keeps the read-only list', (tester) async {
    await _pump(tester, _team(myRole: .analyst));

    expect(find.byKey(E2eKeys.brandTeamAdd), findsNothing);
    expect(find.byKey(E2eKeys.brandMemberMenu('k.holm')), findsNothing);
    expect(find.text('@k.holm'), findsOneWidget);
  });

  testWidgets('a manager cannot hold the budget and the menu says why', (
    tester,
  ) async {
    await _pump(tester, _team());
    await _openMenu(tester, 'k.holm');

    expect(_isEnabled(tester, E2eKeys.brandMemberMakeBilling), isFalse);
    expect(find.byTooltip(_billingTip), findsOneWidget);
  });

  testWidgets('an analyst member cannot hold the budget either', (
    tester,
  ) async {
    await _pump(tester, _team());
    await _openMenu(tester, 's.ek');

    expect(_isEnabled(tester, E2eKeys.brandMemberMakeBilling), isFalse);
    expect(find.byTooltip(_billingTip), findsOneWidget);
  });

  testWidgets('a finance member can be made billing', (tester) async {
    final repository = _team();

    await _pump(tester, repository);
    await _openMenu(tester, 'a.berg');

    expect(_isEnabled(tester, E2eKeys.brandMemberMakeBilling), isTrue);
    expect(find.byTooltip(_billingTip), findsNothing);

    await tester.tap(find.byKey(E2eKeys.brandMemberMakeBilling));
    await tester.pumpAndSettle();

    expect(repository.teamCalls, ['billing:3']);
  });

  testWidgets('the billing member is not offered Make billing', (tester) async {
    await _pump(tester, _team());
    await _openMenu(tester, 'm.lindqvist');

    expect(find.byKey(E2eKeys.brandMemberMakeBilling), findsNothing);
    expect(find.byKey(E2eKeys.brandMemberRemove), findsOneWidget);
  });

  testWidgets('a role is picked from the Change role submenu', (tester) async {
    final repository = _team();

    await _pump(tester, repository);
    await _openMenu(tester, 'k.holm');

    await tester.tap(find.text('Change role'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.brandMemberRole('finance')));
    await tester.pumpAndSettle();

    expect(repository.teamCalls, ['role:2:finance']);
  });

  testWidgets('removing asks first and names the person and the brand', (
    tester,
  ) async {
    final repository = _team();

    await _pump(tester, repository);
    await _openMenu(tester, 's.ek');
    await tester.tap(find.byKey(E2eKeys.brandMemberRemove));
    await tester.pumpAndSettle();

    expect(find.text('Remove s.ek?'), findsOneWidget);
    expect(
      find.text('They lose access to NORDWING right away.'),
      findsOneWidget,
    );
    expect(repository.teamCalls, isEmpty);

    await tester.tap(find.byKey(E2eKeys.brandMemberRemoveConfirm));
    await tester.pumpAndSettle();

    expect(repository.teamCalls, ['remove:4']);
    expect(find.text('Remove s.ek?'), findsNothing);
  });

  testWidgets('cancelling the confirmation removes nobody', (tester) async {
    final repository = _team();

    await _pump(tester, repository);
    await _openMenu(tester, 's.ek');
    await tester.tap(find.byKey(E2eKeys.brandMemberRemove));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.teamCalls, isEmpty);
    expect(find.text('Remove s.ek?'), findsNothing);
  });

  testWidgets('a member the server removed leaves the list at once', (
    tester,
  ) async {
    final repository = _team()
      ..nextTeamBrand = brandFixture(members: const [_owner, _manager]);

    await _pump(tester, repository);
    await _openMenu(tester, 's.ek');
    await tester.tap(find.byKey(E2eKeys.brandMemberRemove));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.brandMemberRemoveConfirm));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.brandMemberRow('s.ek')), findsNothing);
    expect(repository.brandCalls, ['nordwing']);
  });

  testWidgets('the server\'s own sentence is shown when a change is refused', (
    tester,
  ) async {
    final repository = _team()
      ..failTeamNext = _refusal(409, 'The last Owner cannot be removed.');

    await _pump(tester, repository);
    await _openMenu(tester, 'k.holm');
    await tester.tap(find.byKey(E2eKeys.brandMemberRemove));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(E2eKeys.brandMemberRemoveConfirm));
    await tester.pumpAndSettle();

    expect(find.text('The last Owner cannot be removed.'), findsOneWidget);
    expect(find.byKey(E2eKeys.brandMemberRow('k.holm')), findsOneWidget);
  });

  testWidgets('a refusal with no sentence falls back to a plain one', (
    tester,
  ) async {
    final repository = _team()..failTeamNext = StateError('offline');

    await _pump(tester, repository);
    await _openMenu(tester, 'a.berg');
    await tester.tap(find.byKey(E2eKeys.brandMemberMakeBilling));
    await tester.pumpAndSettle();

    expect(find.text("That didn't go through. Try again."), findsOneWidget);
  });
}
