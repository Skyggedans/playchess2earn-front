// Pixel goldens: rasterised on Linux with the bundled fonts at DPR 1. The tag
// lets a host that renders differently leave them out with one flag,
// `flutter test --exclude-tags golden`, instead of editing the files.
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/pages/sponsors_page.dart';

import '../features/sponsor/sponsor_fakes.dart';
import '../support/pump_at.dart';

/// A picture of the public `/sponsors` page at each of its two frames.
///
/// `sponsors_page_test` pins what has a number — which tier is featured,
/// how many tiles the board draws, where the last one spans. This pins what
/// has none: the tiers' fills, the five steps and the arrows between them,
/// the preview art in every placement tile, the directory's rhythm.
///
/// Regenerate with `flutter test test/goldens --update-goldens`, never across
/// the whole tree. Rasterised on Linux; a CI host that renders differently has
/// to either match it or skip them.
///
/// The view is set to the full frame height rather than scrolled — the page is
/// a scroll view, and a shorter viewport would photograph the top of it and
/// silently drop the directory off the bottom. Which is what it was doing:
/// both frames were captured a pixel or four short of their own content, and
/// the directory this file exists to photograph was not in either picture.
///
/// **Both numbers passed to [_shoot] are the window's, and the page lays out
/// inside [GlobalUiScale]** — a 1440 desktop reaches it as 1200 logical
/// pixels, so the height must be the logical page's times the factor. There is
/// no assertion that can catch a frame that is too short; after changing
/// anything about this page, check that the bottom of each picture is empty.
///
/// The listings' `logoUrl` stays null: `BrandLogo` would reach for the network.
FakeSponsorRepository _repository() => FakeSponsorRepository()
  ..nextPackages = sponsorPackagesFixture()
  ..nextPlacements = sponsorPlacementsFixture()
  ..nextDirectory = const [
    SponsorListing(
      slug: 'nordwing',
      name: 'Nordwing',
      categoryLabel: 'Airline',
    ),
    SponsorListing(
      slug: 'kestrel',
      name: 'Kestrel Air',
      categoryLabel: 'Travel',
    ),
  ];

Future<void> _shoot(WidgetTester tester, double width, double height) async {
  await pumpAtWidth(
    tester,
    width,
    const SponsorsPage(),
    height: height,
    settle: const Duration(milliseconds: 200),
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => _repository()),
      ],
      child: shell,
    ),
  );

  // The coin in the prices and the knight in the puzzle tile are SVGs, parsed
  // off the main thread: they lay out at the right size on the first frame
  // and only paint on a later one. Two timed pumps rather than
  // `pumpAndSettle`, to match the puzzle frames next door.
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('desktop 1440', (tester) async {
    await _shoot(tester, 1440, 2460);

    await expectLater(
      find.byType(SponsorsPage),
      matchesGoldenFile('goldens/sponsors_desktop_1440.png'),
    );
  });

  testWidgets('mobile 390', (tester) async {
    await _shoot(tester, 390, 5580);

    await expectLater(
      find.byType(SponsorsPage),
      matchesGoldenFile('goldens/sponsors_mobile_390.png'),
    );
  });
}
