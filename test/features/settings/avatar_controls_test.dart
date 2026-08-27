import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/profile_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/tile_avatar.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _user = User(id: 1, email: 'me@test', nickname: 'winged004');

/// Records that the button asked for a file, and hands back nothing — which is
/// what a cancelled picker does, so the flow stops there.
class _RecordingFilePicker extends FilePicker {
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

    return null;
  }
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

  testWidgets('the tile is handed the stored picture', (tester) async {
    await _pump(tester, avatarUrl: 'https://example.invalid/a.png');

    final avatar = tester.widget<TileAvatar>(find.byType(TileAvatar).first);

    expect(avatar.imageUrl, 'https://example.invalid/a.png');
  });
}
