import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/board_appearance_preview.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/board_theme_picker.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/game_layout_setting.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/piece_set_picker.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_status_cards.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';

/// Settings → Game preferences: premove, promotion, confirmations, sounds,
/// whether spectators see the player in recorded games, plus the real
/// chessground piece set and board theme (with a live preview board).
class GameSection extends ConsumerWidget {
  const GameSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.game;

    void save(UserSettings next) =>
        ref.read(userSettingsProvider.notifier).save(next);

    return ref
        .watch(userSettingsProvider)
        .when(
          data: (settings) => SettingsCard(
            title: t.title,
            children: [
              SettingsRow(
                label: t.premove,
                description: t.premoveDesc,
                control: SettingsToggle(
                  key: E2eKeys.settingsToggle('premove'),
                  isOn: settings.premove,
                  onChanged: (v) => save(settings.copyWith(premove: v)),
                ),
              ),
              SettingsRow(
                label: t.autoQueen,
                description: t.autoQueenDesc,
                control: SettingsToggle(
                  isOn: settings.autoQueen,
                  onChanged: (v) => save(settings.copyWith(autoQueen: v)),
                ),
              ),
              SettingsRow(
                label: t.confirmResign,
                description: t.confirmResignDesc,
                control: SettingsToggle(
                  isOn: settings.confirmResign,
                  onChanged: (v) => save(settings.copyWith(confirmResign: v)),
                ),
              ),
              // No audio in the app at all — no package, no playback — so the
              // row says so rather than offering a switch that would promise
              // a sound nothing can make. The stored flag stays on the wire:
              // the preference is the player's as soon as there is sound.
              SettingsRow(
                label: t.moveSounds,
                description: t.moveSoundsDesc,
                control: const UnbuiltControl(),
              ),
              SettingsRow(
                label: t.showToSpectators,
                description: t.showToSpectatorsDesc,
                control: SettingsToggle(
                  isOn: settings.isShownToSpectators,
                  onChanged: (v) =>
                      save(settings.copyWith(isShownToSpectators: v)),
                ),
              ),
              const GameLayoutSetting(),
              const SizedBox(height: 18),
              Center(
                child: BoardAppearancePreview(
                  pieceSet: settings.pieceSet,
                  theme: settings.boardTheme,
                ),
              ),
              const SizedBox(height: 20),
              Text(t.pieceSet, style: AppText.bodyStrong),
              const SizedBox(height: 12),
              PieceSetPicker(
                selected: settings.pieceSet,
                onSelect: (v) => save(settings.copyWith(pieceSet: v)),
              ),
              const SizedBox(height: 20),
              Text(t.boardTheme, style: AppText.bodyStrong),
              const SizedBox(height: 3),
              Text(
                t.boardThemeDesc,
                style: AppText.caption.copyWith(color: Palette.inkDim),
              ),
              const SizedBox(height: 12),
              BoardThemePicker(
                selected: settings.boardTheme,
                onSelect: (v) => save(settings.copyWith(boardTheme: v)),
              ),
            ],
          ),
          loading: () => const SettingsLoadingCard(),
          error: (_, _) => const SettingsErrorCard(),
        );
  }
}
