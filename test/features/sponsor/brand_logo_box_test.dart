import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo_box.dart';

import '../../support/pump_at.dart';
import 'sponsor_fakes.dart';

/// The storyboard's dashed logo box: the way to give a brand its logo from
/// the step that attaches it, without leaving the wizard.
void main() {
  late FakeSponsorRepository repository;
  late List<String?> uploaded;
  late List<String?> errors;

  setUp(() {
    repository = FakeSponsorRepository();
    uploaded = [];
    errors = [];
  });

  Future<void> pump(
    WidgetTester tester, {
    String? logoUrl,
    String? slug = 'nordwing',
    bool isEditable = true,
  }) => pumpAtWidth(
    tester,
    600,
    Align(
      alignment: .topLeft,
      child: BrandLogoBox(
        name: 'NORDWING',
        logoUrl: logoUrl,
        accent: '#c9d645',
        slug: slug,
        isEditable: isEditable,
        onUploaded: uploaded.add,
        onError: errors.add,
      ),
    ),
    scope: (shell) => ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: shell,
    ),
  );

  testWidgets(
    'a brand without a logo gets the dashed box, and a pick fills it',
    (tester) async {
      final picker = _RecordingFilePicker(answer: _png);

      FilePicker.platform = picker;
      repository.nextBrand = brandFixture().copyWith(
        logoUrl: 'https://cdn.example.com/nw.png',
      );

      await pump(tester);

      expect(find.text('✦'), findsOneWidget);
      expect(find.byType(BrandLogo), findsNothing);

      await tester.tap(find.byKey(BrandLogoBox.uploadKey));
      await tester.pumpAndSettle();

      expect(picker.pickCalls, 1);
      expect(repository.lastLogoBytes, _png);
      expect(uploaded, ['https://cdn.example.com/nw.png']);
      expect(errors, [null]);
    },
  );

  testWidgets('a file the server would refuse is refused here, in words', (
    tester,
  ) async {
    FilePicker.platform = _RecordingFilePicker(answer: _heic);

    await pump(tester);

    await tester.tap(find.byKey(BrandLogoBox.uploadKey));
    await tester.pumpAndSettle();

    expect(repository.lastLogoBytes, isNull);
    expect(uploaded, isEmpty);
    expect(errors, ['A logo must be a PNG or JPEG image.']);
  });

  testWidgets('a brand with a logo shows it, and can still replace it', (
    tester,
  ) async {
    FilePicker.platform = _RecordingFilePicker();

    await pump(tester, logoUrl: 'https://cdn.example.com/nw.png');

    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.text('✦'), findsNothing);
    expect(find.byKey(BrandLogoBox.uploadKey), findsOneWidget);
  });

  testWidgets('a role that may not edit the kit sees the initial and no box', (
    tester,
  ) async {
    await pump(tester, isEditable: false);

    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.text('✦'), findsNothing);
    expect(find.byKey(BrandLogoBox.uploadKey), findsNothing);
  });

  testWidgets('a brand the list has not caught up with cannot be written', (
    tester,
  ) async {
    await pump(tester, slug: null);

    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.byKey(BrandLogoBox.uploadKey), findsNothing);
  });
}

/// Records that the box asked for a file, and answers with [answer] — null by
/// default, which is what a cancelled picker does.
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

/// The first bytes of a file, as the picker would hand them over.
Uint8List _bytes(List<int> head, {int length = 64}) =>
    Uint8List.fromList([...head, ...List.filled(length - head.length, 0)]);

Uint8List get _png => _bytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

/// An iPhone photo's ISO-BMFF header: `....ftypheic`.
Uint8List get _heic => _bytes([0, 0, 0, 24, ...'ftypheic'.codeUnits]);
