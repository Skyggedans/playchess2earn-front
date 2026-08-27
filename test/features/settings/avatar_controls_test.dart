import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/profile_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/tile_avatar.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _user = User(id: 1, email: 'me@test', nickname: 'winged004');

/// Records that the button asked for a file, and answers with [answer] — null
/// by default, which is what a cancelled picker does, so the flow stops there.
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
      PlatformFile(name: 'picture.png', size: bytes.length, bytes: bytes),
    ]);
  }
}

/// The first bytes of a file, as the picker would hand them over.
Uint8List _bytes(List<int> head, {int length = 64}) =>
    Uint8List.fromList([...head, ...List.filled(length - head.length, 0)]);

/// An iPhone photo's ISO-BMFF header: `....ftypheic`.
Uint8List get _heic => _bytes([0, 0, 0, 24, ...'ftypheic'.codeUnits]);

Future<void> _pickAndSettle(WidgetTester tester) async {
  await tester.tap(find.text('Change avatar'));
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester, {String? avatarUrl}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => _user.copyWith(avatarUrl: avatarUrl),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: ProfileSection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  // Both buttons were `onPressed: () {}` — offered, pressable, and inert. The
  // endpoints behind them had been complete the whole time; what was missing
  // was a multipart binding that carried a filename.
  testWidgets('changing an avatar is offered by a button that does something', (
    tester,
  ) async {
    // Reading `FilePicker.platform` first would throw: the real one is a late
    // field that only the plugin registrant initialises, and no plugins are
    // registered under `flutter test`.
    final picker = _RecordingFilePicker();

    FilePicker.platform = picker;

    await _pump(tester);

    await tester.tap(find.text('Change avatar'));
    await tester.pumpAndSettle();

    expect(picker.pickCalls, 1);
  });

  testWidgets('removing is not offered when there is nothing to remove', (
    tester,
  ) async {
    // A button that removes nothing is the same class of lie as a stat tile
    // that invents a number.
    await _pump(tester);

    expect(find.text('Remove'), findsNothing);
  });

  testWidgets('removing appears once a picture is set', (tester) async {
    await _pump(tester, avatarUrl: 'https://example.invalid/a.png');

    expect(find.text('Remove'), findsOneWidget);
  });

  testWidgets('a file that is not a picture is not called a png', (
    tester,
  ) async {
    // It used to read "That file is a png. Choose a JPEG or PNG." — built from
    // the extension, which is exactly the thing that lied. The picker only
    // offers jpg/jpeg/png, so naming the extension could never say anything.
    FilePicker.platform = _RecordingFilePicker(
      answer: _bytes('<html>not an image at all</html>'.codeUnits),
    );

    await _pump(tester);
    await _pickAndSettle(tester);

    expect(
      find.text(
        "That file isn't a picture we can read, whatever it is named. "
        'Choose a JPEG or PNG.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a phone photo is named, and says what to change', (
    tester,
  ) async {
    // The one refusal a person can actually act on, which is why the client
    // sniffs at all rather than leaving every judgement to the server.
    FilePicker.platform = _RecordingFilePicker(answer: _heic);

    await _pump(tester);
    await _pickAndSettle(tester);

    expect(find.textContaining('HEIC'), findsOneWidget);
    expect(find.textContaining('Most Compatible'), findsOneWidget);
  });

  testWidgets('a file past the size limit names both numbers', (tester) async {
    FilePicker.platform = _RecordingFilePicker(
      answer: _bytes([0x89, 0x50, 0x4E, 0x47], length: 3 * 1024 * 1024),
    );

    await _pump(tester);
    await _pickAndSettle(tester);

    expect(find.textContaining('The limit is'), findsOneWidget);
  });

  testWidgets('the tile is handed the stored picture', (tester) async {
    await _pump(tester, avatarUrl: 'https://example.invalid/a.png');

    final avatar = tester.widget<TileAvatar>(find.byType(TileAvatar).first);

    expect(avatar.imageUrl, 'https://example.invalid/a.png');
  });
}
