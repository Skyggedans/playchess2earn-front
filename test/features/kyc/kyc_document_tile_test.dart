import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_image_picker_provider.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/data/pickers/platform_kyc_image_picker.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/kyc_image_picker.dart';
import 'package:playchess2earn/src/features/kyc/domain/repositories/kyc_repository.dart';
import 'package:playchess2earn/src/features/kyc/presentation/widgets/kyc_document_tile.dart';

const _standing = KycStanding(
  status: .notStarted,
  isVerified: false,
  reviewEtaHours: 2,
  canSubmit: false,
  maxDocumentBytes: 4194304,
  acceptedContentTypes: ['image/jpeg', 'image/png'],
);

final _png = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  ...List.filled(12, 0),
]);

class _FakePicker implements KycImagePicker {
  final calls = <String>[];

  @override
  Future<KycPickedImage?> pickDocument() async {
    calls.add('pickDocument');

    return KycPickedImage(bytes: _png, name: 'passport.png');
  }

  @override
  Future<KycPickedImage?> takeSelfie() async {
    calls.add('takeSelfie');

    return KycPickedImage(bytes: _png, name: 'me.png');
  }
}

/// A picker that cannot open at all.
class _BrokenPicker implements KycImagePicker {
  @override
  Future<KycPickedImage?> pickDocument() async =>
      throw StateError('no file picker on this platform');

  @override
  Future<KycPickedImage?> takeSelfie() async =>
      throw StateError('no camera on this platform');
}

class _FakeRepository implements KycRepository {
  final names = <String>[];

  @override
  Future<KycStanding> getStanding() async => _standing;

  @override
  Future<KycStanding> uploadDocument({
    required KycDocumentKind kind,
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    names.add(filename);

    return _standing;
  }

  @override
  Future<KycStanding> submit() async => _standing;
}

Future<void> _pump(
  WidgetTester tester, {
  required KycDocumentKind kind,
  required KycImagePicker picker,
  required KycRepository repository,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        kycImagePickerProvider.overrideWithValue(picker),
        kycRepositoryProvider.overrideWithValue(repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: KycDocumentTile(
              kind: kind,
              document: null,
              maxBytes: 4194304,
              isEnabled: true,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the selfie tile takes the photo with the camera', (
    tester,
  ) async {
    final picker = _FakePicker();

    await _pump(
      tester,
      kind: .selfie,
      picker: picker,
      repository: _FakeRepository(),
    );

    expect(find.text('Take a selfie'), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.kycUpload('selfie')));
    await tester.pumpAndSettle();

    expect(picker.calls, ['takeSelfie']);
  });

  testWidgets('the ID tile picks a file', (tester) async {
    final picker = _FakePicker();

    await _pump(
      tester,
      kind: .idDocument,
      picker: picker,
      repository: _FakeRepository(),
    );

    await tester.tap(find.byKey(E2eKeys.kycUpload('idDocument')));
    await tester.pumpAndSettle();

    expect(picker.calls, ['pickDocument']);
  });

  testWidgets('a picker that cannot open says so on the tile', (tester) async {
    final repository = _FakeRepository();

    await _pump(
      tester,
      kind: .idDocument,
      picker: _BrokenPicker(),
      repository: repository,
    );

    await tester.tap(find.byKey(E2eKeys.kycUpload('idDocument')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining("That photo couldn't be opened"),
      findsOneWidget,
    );
    expect(
      find.textContaining('no file picker on this platform'),
      findsOneWidget,
    );
    expect(repository.names, isEmpty);
  });

  testWidgets("the upload carries the photo's own name", (tester) async {
    final repository = _FakeRepository();

    await _pump(
      tester,
      kind: .selfie,
      picker: _FakePicker(),
      repository: repository,
    );

    await tester.tap(find.byKey(E2eKeys.kycUpload('selfie')));
    await tester.pumpAndSettle();

    expect(repository.names, ['me.png']);
  });

  test('a camera that cannot open falls back to choosing a file', () async {
    var asked = 0;
    final picker = PlatformKycImagePicker(
      camera: () async => throw PlatformException(code: 'camera_access_denied'),
      file: () async {
        asked++;

        return KycPickedImage(bytes: _png, name: 'chosen.png');
      },
    );

    final image = await picker.takeSelfie();

    expect(asked, 1);
    expect(image?.name, 'chosen.png');
  });

  test('a camera that cannot exist on this platform falls back to choosing a '
      'file', () async {
    // What image_picker throws where there is no camera to open: a desktop
    // with no camera delegate, or a platform with no implementation at all.
    final failures = <Object Function()>[
      () => StateError('no camera delegate is set'),
      () => UnimplementedError('pickImage() has not been implemented.'),
      () => Exception('the camera could not be started'),
    ];

    for (final failure in failures) {
      var asked = 0;
      final picker = PlatformKycImagePicker(
        camera: () async => throw failure(),
        file: () async {
          asked++;

          return KycPickedImage(bytes: _png, name: 'chosen.png');
        },
      );

      final image = await picker.takeSelfie();

      expect(asked, 1, reason: '${failure()}');
      expect(image?.name, 'chosen.png');
    }
  });

  test('a photo taken with the camera keeps its name', () async {
    final picker = PlatformKycImagePicker(
      camera: () async => XFile.fromData(_png, path: '/camera/shot.png'),
      file: () async => fail('the camera worked'),
    );

    final image = await picker.takeSelfie();

    expect(image?.name, 'shot.png');
    expect(image?.bytes, _png);
  });
}
