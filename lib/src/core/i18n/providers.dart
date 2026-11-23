import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_local_datasource.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
AppLanguageLocalDataSource appLanguageLocalDataSource(Ref ref) =>
    const AppLanguageLocalDataSource();

/// The language the site is in (EG-804), for widgets: the `MaterialApp`'s
/// locale and direction, the picker's tick, the coach's `lang`.
///
/// Starts where `main()` left it — [bootAppLanguage] has applied the stored
/// or the device language before the first frame — so it is never drawn in
/// one language and then another. [select] is a player's choice: applied to
/// the running app at once, without a reload, and remembered on this device.
@Riverpod(keepAlive: true)
class AppLanguageNotifier extends _$AppLanguageNotifier {
  @override
  AppLanguage build() => activeAppLanguage;

  Future<void> select(AppLanguage language) async {
    await applyAppLanguage(language);

    state = language;

    await ref.read(appLanguageLocalDataSourceProvider).write(language);
  }
}
