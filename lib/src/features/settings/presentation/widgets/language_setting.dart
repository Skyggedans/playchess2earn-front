import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/i18n/widgets/language_picker.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';

/// Settings → Game: the language the site is in (EG-804), named in itself,
/// opening the same picker as the account menu. Kept on this device, like the
/// sounds and the layout beside it, so it reads its own provider rather than
/// the account's settings.
class LanguageSetting extends ConsumerWidget {
  const LanguageSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.game;
    final language = ref.watch(appLanguageProvider);

    return SettingsRow(
      label: t.language,
      description: t.languageDesc,
      control: GhostButton(
        key: E2eKeys.settingsLanguage,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        onPressed: () => showLanguagePicker(context),
        child: Row(
          mainAxisSize: .min,
          spacing: 6,
          children: [
            Text(language.nativeName, style: AppText.bodyStrong),
            const Icon(Icons.arrow_drop_down, size: 18, color: Palette.inkDim),
          ],
        ),
      ),
    );
  }
}
