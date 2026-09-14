import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/brand_accents.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/accent_swatch_row.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo_box.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';

import '../../support/pump_at.dart';
import '../sponsor/sponsor_fakes.dart';

/// The wizard's sponsorship step once a registered brand is attached.
///
/// The design frame draws the brand as a logo box and a wordmark in its own
/// accent, with a "+◎500 to pool" chip once the contribution is more than
/// nothing — not a coloured dot beside a name. And a brand is picked by id:
/// two brands may well share a name, and a picker keyed on the name lit both.
///
/// Under it, the design's four accent swatches. Where a pick lands depends on
/// who the sponsor is: a registered brand's accent is its kit's, so the pick
/// writes the kit (and only for a role that may); a credited name has no kit,
/// so the pick is the draft's alone.
void main() {
  late ProviderContainer container;
  late FakeSponsorRepository repository;

  TournamentDraft draft() => container.read(tournamentCreateControllerProvider);

  TournamentCreateController controller() =>
      container.read(tournamentCreateControllerProvider.notifier);

  Future<void> pump(
    WidgetTester tester, {
    List<BrandSummary> brands = const [],
  }) async {
    repository = FakeSponsorRepository();

    container = ProviderContainer(
      overrides: [
        myBrandsProvider.overrideWith((ref) async => brands),
        sponsorRepositoryProvider.overrideWith((ref) => repository),
      ],
    );

    addTearDown(container.dispose);

    await pumpAtWidth(
      tester,
      900,
      const SingleChildScrollView(child: WizardSponsorStep()),
      scope: (shell) =>
          UncontrolledProviderScope(container: container, child: shell),
    );

    await tester.pumpAndSettle();
  }

  Future<void> toggleOn(WidgetTester tester) async {
    await tester.tap(find.byType(MiniSwitch));
    await tester.pumpAndSettle();
  }

  /// The chip's own box, found by the brand id it is keyed on.
  BoxDecoration chipBox(WidgetTester tester, int id) {
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byKey(ValueKey(id)),
            matching: find.byType(Container),
          )
          .first,
    );

    return container.decoration! as BoxDecoration;
  }

  bool isChipSelected(WidgetTester tester, int id) =>
      chipBox(tester, id).border!.top.width == 2;

  AccentSwatchRow swatches(WidgetTester tester) =>
      tester.widget<AccentSwatchRow>(find.byType(AccentSwatchRow));

  Future<void> pickSwatch(WidgetTester tester, String hex) async {
    await tester.tap(find.byKey(ValueKey(hex)));
    await tester.pumpAndSettle();
  }

  testWidgets('attaching a brand draws its logo, not a dot', (tester) async {
    await pump(tester, brands: [brandSummaryFixture(logoUrl: _logo)]);

    expect(find.byType(BrandLogo), findsNothing);

    await toggleOn(tester);

    // Once on the chip and once in the preview beneath the picker.
    expect(find.byType(BrandLogo), findsNWidgets(2));
    expect(draft().sponsorId, 42);

    final logos = tester
        .widgetList<BrandLogo>(find.byType(BrandLogo))
        .map((logo) => logo.size)
        .toList();

    expect(logos, containsAll([28.0, 40.0]));
  });

  testWidgets(
    'a brand without a logo is offered the dashed box, and fills it',
    (tester) async {
      // The design frame's logo box is an affordance as much as a picture: a
      // kit with no logo yet gets the dashed ✦ box right here, and a pick
      // writes the kit and repaints the draft without leaving the wizard.
      final picker = _RecordingFilePicker(answer: _png);

      FilePicker.platform = picker;

      await pump(tester, brands: [brandSummaryFixture()]);
      await toggleOn(tester);

      repository.nextBrand = brandFixture().copyWith(logoUrl: _logo);

      expect(find.text('✦'), findsOneWidget);
      expect(draft().sponsorLogoUrl, isNull);

      await tester.tap(find.byKey(BrandLogoBox.uploadKey));
      await tester.pumpAndSettle();

      expect(picker.pickCalls, 1);
      expect(repository.lastLogoBytes, _png);
      expect(draft().sponsorLogoUrl, _logo);
      expect(find.text('✦'), findsNothing);
    },
  );

  testWidgets('a role that may not edit the kit gets no logo box', (
    tester,
  ) async {
    await pump(tester, brands: [brandSummaryFixture(myRole: .analyst)]);
    await toggleOn(tester);

    expect(find.text('✦'), findsNothing);
    expect(find.byKey(BrandLogoBox.uploadKey), findsNothing);
  });

  testWidgets('the preview names the brand in its own accent', (tester) async {
    await pump(tester, brands: [brandSummaryFixture()]);
    await toggleOn(tester);

    final wordmark = tester.renderObject<RenderParagraph>(
      find.text('NORDWING').last,
    );

    expect(wordmark.text.style?.color, sponsorAccent('#c9d645'));
  });

  testWidgets('a contribution becomes a "+◎500 to pool" chip', (tester) async {
    await pump(tester, brands: [brandSummaryFixture()]);
    await toggleOn(tester);

    // Nothing to add yet: no chip, and no stray "to pool" anywhere.
    expect(find.byType(Pill), findsNothing);
    expect(find.textContaining('to pool'), findsNothing);

    controller().setSponsorAmount(500);
    await tester.pumpAndSettle();

    final pill = find.byType(Pill);

    expect(pill, findsOneWidget);
    expect(
      find.descendant(of: pill, matching: find.textContaining('to pool')),
      findsOneWidget,
    );
    expect(find.descendant(of: pill, matching: find.text('+')), findsOneWidget);
    // The coin is the mark, never a glyph in the template.
    expect(
      find.descendant(of: pill, matching: find.byType(Coin)),
      findsOneWidget,
    );
    expect(find.textContaining('◎'), findsNothing);
    expect(find.text('500 to pool'), findsOneWidget);

    final amount = tester.renderObject<RenderParagraph>(
      find.text('500 to pool'),
    );

    expect(amount.text.style?.color, sponsorAccent('#c9d645'));
  });

  testWidgets('a dark accent keeps the preview readable', (tester) async {
    // The wash still carries the brand; the wordmark and the chip's text take
    // the ink that reads on the dialog's navy, as the lobby tag and the band
    // do. A brand may well pick a navy of its own.
    await pump(
      tester,
      brands: [brandSummaryFixture().copyWith(accent: '#1f3a8a')],
    );
    await toggleOn(tester);

    controller().setSponsorAmount(500);
    await tester.pumpAndSettle();

    final tone = sponsorAccent('#1f3a8a');
    final ink = inkOn(Palette.navy1);

    final wordmark = tester.renderObject<RenderParagraph>(
      find.text('NORDWING').last,
    );

    expect(wordmark.text.style?.color, ink);
    expect(wordmark.text.style?.color, isNot(tone));

    final amount = tester.renderObject<RenderParagraph>(
      find.text('500 to pool'),
    );

    expect(amount.text.style?.color, ink);

    final pillBox = tester.widget<Container>(
      find
          .descendant(of: find.byType(Pill), matching: find.byType(Container))
          .first,
    );

    expect(
      (pillBox.decoration! as BoxDecoration).color,
      tone.withValues(alpha: 0.14),
    );
  });

  testWidgets('the preview sits right under the brand chips', (tester) async {
    // As the design frame stacks it: the chips, then the logo box and the
    // wordmark, and only then the kit caption and the credit-instead action —
    // not two rows of secondary text between the choice and its preview.
    await pump(tester, brands: [brandSummaryFixture(logoUrl: _logo)]);
    await toggleOn(tester);

    final chip = tester.getBottomLeft(find.byKey(const ValueKey(42))).dy;

    final preview = tester
        .getTopLeft(
          find.byWidgetPredicate(
            (widget) => widget is BrandLogo && widget.size == 40,
          ),
        )
        .dy;

    final caption = tester.getTopLeft(find.textContaining('brand kit')).dy;
    final credit = tester.getTopLeft(find.text('Credit a brand instead')).dy;

    expect(preview, greaterThan(chip));
    expect(preview, lessThan(caption));
    expect(caption, lessThan(credit));
  });

  testWidgets('the chip follows the amount, and goes when it is zero', (
    tester,
  ) async {
    await pump(tester, brands: [brandSummaryFixture()]);
    await toggleOn(tester);

    controller().setSponsorAmount(150);
    await tester.pumpAndSettle();

    expect(find.text('150 to pool'), findsOneWidget);

    controller().setSponsorAmount(0);
    await tester.pumpAndSettle();

    expect(find.byType(Pill), findsNothing);
  });

  testWidgets('the picker lights the brand by id, not by name', (tester) async {
    // Two brands, one name: the organizer acts for both the group and its
    // regional entity. Only the one whose id is in the draft is selected.
    final brands = [
      brandSummaryFixture(),
      brandSummaryFixture(slug: 'nordwing-eu').copyWith(id: 7),
    ];

    await pump(tester, brands: brands);
    await toggleOn(tester);

    expect(draft().sponsorId, 42);
    expect(isChipSelected(tester, 42), isTrue);
    expect(isChipSelected(tester, 7), isFalse);

    await tester.tap(find.byKey(const ValueKey(7)));
    await tester.pumpAndSettle();

    expect(draft().sponsorId, 7);
    expect(isChipSelected(tester, 42), isFalse);
    expect(isChipSelected(tester, 7), isTrue);
  });

  testWidgets('switching a picked brand to a credit drops the preview', (
    tester,
  ) async {
    await pump(tester, brands: [brandSummaryFixture(logoUrl: _logo)]);
    await toggleOn(tester);

    controller().setSponsorAmount(500);
    await tester.pumpAndSettle();

    expect(find.byType(BrandLogo), findsNWidgets(2));
    expect(find.byType(Pill), findsOneWidget);

    await tester.tap(find.text('Credit a brand instead'));
    await tester.pumpAndSettle();

    // The id goes with the brand, and the preview with the id: a credited
    // name must not wear the kit — or the money — of the brand it replaced.
    expect(draft().sponsorId, isNull);
    expect(draft().sponsorAmount, 0);
    expect(find.byType(BrandLogo), findsNothing);
    expect(find.byType(Pill), findsNothing);
  });

  testWidgets('a credited brand gets no logo box and no chip', (tester) async {
    await pump(tester);
    await toggleOn(tester);

    // No brands: the step falls to the credit-only name field.
    expect(draft().sponsorId, isNull);
    expect(draft().sponsorName, '');
    expect(find.byType(BrandLogo), findsNothing);
    expect(find.byType(Pill), findsNothing);
  });

  testWidgets('no sponsor, no swatches', (tester) async {
    await pump(tester, brands: [brandSummaryFixture()]);

    expect(find.byType(AccentSwatchRow), findsNothing);
  });

  testWidgets('a pick on a registered brand writes its kit and repaints', (
    tester,
  ) async {
    await pump(tester, brands: [brandSummaryFixture()]);
    await toggleOn(tester);

    expect(swatches(tester).isEnabled, isTrue);
    expect(swatches(tester).selected, '#c9d645');
    expect(find.text("Saved to NORDWING's brand kit"), findsOneWidget);

    await pickSwatch(tester, '#5b6cf0');

    // The kit is the truth every surface paints from, so the pick is a
    // write — and the draft follows at once, so the rail and the preview
    // repaint without waiting for the list to come back.
    expect(repository.lastEdit?.accent, '#5b6cf0');
    expect(draft().sponsorAccent, '#5b6cf0');
    expect(swatches(tester).selected, '#5b6cf0');

    final wordmark = tester.renderObject<RenderParagraph>(
      find.text('NORDWING').last,
    );

    expect(wordmark.text.style?.color, sponsorAccent('#5b6cf0'));
  });

  testWidgets('a refused kit write says so and leaves the draft alone', (
    tester,
  ) async {
    await pump(tester, brands: [brandSummaryFixture()]);
    await toggleOn(tester);

    repository.failWith = Exception('nope');

    await pickSwatch(tester, '#5b6cf0');

    expect(draft().sponsorAccent, '#c9d645');
    expect(find.text('Could not save the accent.'), findsOneWidget);
    expect(find.text("Saved to NORDWING's brand kit"), findsNothing);
  });

  testWidgets('a role that may not edit the kit sees the swatches locked', (
    tester,
  ) async {
    // Finance may spend for the brand, so the toggle picks it — but the kit
    // is the owner's and the manager's to change.
    await pump(tester, brands: [brandSummaryFixture(myRole: .finance)]);
    await toggleOn(tester);

    expect(draft().sponsorId, 42);
    expect(swatches(tester).isEnabled, isFalse);
    expect(
      find.textContaining("come from NORDWING's brand kit"),
      findsOneWidget,
    );
    expect(find.text("Saved to NORDWING's brand kit"), findsNothing);

    await pickSwatch(tester, '#5b6cf0');

    expect(repository.lastEdit, isNull);
    expect(draft().sponsorAccent, '#c9d645');
  });

  testWidgets('a credited sponsor keeps its accent while the name is typed', (
    tester,
  ) async {
    await pump(tester);
    await toggleOn(tester);

    expect(swatches(tester).isEnabled, isTrue);
    expect(swatches(tester).selected, isNull);

    await pickSwatch(tester, '#38cc5d');

    // No kit to write: the draft is the whole story.
    expect(repository.lastEdit, isNull);
    expect(draft().sponsorAccent, '#38cc5d');

    // The name field fires per keystroke, and each one used to clear the
    // accent along with the brand it assumed was being replaced.
    await tester.enterText(find.byType(TextFormField), 'NORD');
    await tester.pumpAndSettle();

    expect(draft().sponsorName, 'NORD');
    expect(draft().sponsorId, isNull);
    expect(draft().sponsorAccent, '#38cc5d');
    expect(swatches(tester).selected, '#38cc5d');
  });

  testWidgets('a brand seeded before its list arrives gets inert swatches', (
    tester,
  ) async {
    // The launch flow seeds the brand before the wizard opens; the list may
    // still be empty. Nothing to write against, so nothing to pick — and
    // nothing to throw on.
    await pump(tester);

    controller().selectSponsorBrand(
      sponsorId: 42,
      name: 'NORDWING',
      accent: '#c9d645',
    );
    await tester.pumpAndSettle();

    for (final hex in brandAccentPresets) {
      expect(find.byKey(ValueKey(hex)), findsOneWidget, reason: '$hex missing');
    }

    expect(swatches(tester).isEnabled, isFalse);

    await pickSwatch(tester, '#5b6cf0');

    expect(repository.lastEdit, isNull);
    expect(draft().sponsorAccent, '#c9d645');
  });
}

const String _logo = 'https://cdn.example.com/nw.png';

/// Records that the box asked for a file, and answers with [answer].
class _RecordingFilePicker extends FilePicker {
  _RecordingFilePicker({this.answer});

  final Uint8List? answer;

  var pickCalls = 0;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    pickCalls += 1;

    final bytes = answer;

    if (bytes == null) return null;

    return FilePickerResult([
      PlatformFile(name: 'logo.png', size: bytes.length, bytes: bytes),
    ]);
  }
}

Uint8List get _png => Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  ...List.filled(56, 0),
]);
