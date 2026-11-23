import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Opens the language picker over [context]'s page (EG-804).
///
/// Shared by the account menu and Settings → Game, so the list, its order and
/// what a choice does are one thing. A choice applies to the running app —
/// strings, direction, formats — and the picker closes on it.
Future<void> showLanguagePicker(BuildContext context) => showDialog<void>(
  context: context,
  builder: (dialogContext) => const LanguagePickerDialog(),
);

/// Every language the site is offered in, each in its own name — a reader
/// looking for theirs finds it written the way they write it — with the
/// current one ticked.
class LanguagePickerDialog extends ConsumerWidget {
  const LanguagePickerDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appLanguageProvider);

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  context.t.common.language.pickerTitle,
                  style: AppText.h2,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      for (final language in AppLanguage.values)
                        _LanguageOption(
                          language: language,
                          isSelected: language == current,
                          onTap: () {
                            final notifier = ref.read(
                              appLanguageProvider.notifier,
                            );

                            // The builder's context: the page's would pop the
                            // page under the dialog instead.
                            Navigator.of(context).pop();
                            unawaited(notifier.select(language));
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this._language,
    required this._isSelected,
    required this._onTap,
  });

  final AppLanguage _language;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: E2eKeys.languageOption(_language.code),
      borderRadius: BorderRadius.circular(9),
      hoverColor: Palette.navy3,
      onTap: _onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                _language.nativeName,
                style: _isSelected
                    ? AppText.bodyBold.copyWith(color: Palette.yellow)
                    : AppText.bodyBold,
              ),
            ),
            if (_isSelected)
              const Icon(Icons.check_rounded, size: 18, color: Palette.yellow),
          ],
        ),
      ),
    );
  }
}
