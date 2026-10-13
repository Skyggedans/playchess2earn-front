import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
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

/// Settings → Game preferences: premove, promotion, confirmations, sounds, plus
/// the real chessground piece set and board theme (with a live preview board).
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
              SettingsRow(
                label: t.moveSounds,
                control: SettingsToggle(
                  isOn: settings.moveSounds,
                  onChanged: (v) => save(settings.copyWith(moveSounds: v)),
                ),
              ),
              SettingsRow(
                label: t.recordCamera,
                description: t.recordCameraDesc,
                control: SettingsToggle(
                  isOn: settings.recordCameraDefault,
                  onChanged: (v) =>
                      save(settings.copyWith(recordCameraDefault: v)),
                ),
              ),
              SettingsRow(
                label: t.recordScreen,
                description: t.recordScreenDesc,
                control: SettingsToggle(
                  isOn: settings.recordScreenDefault,
                  onChanged: (v) =>
                      save(settings.copyWith(recordScreenDefault: v)),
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
