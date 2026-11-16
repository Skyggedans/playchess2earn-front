import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_status_cards.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';

/// Width of one channel column in the matrix (mockup `.st-ntcols`, 46px).
const double _channelColumnWidth = 46;

/// Settings → Notifications: the per-category push/email matrix plus the
/// weekly digest switch.
class NotificationsSection extends ConsumerWidget {
  const NotificationsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.notifications;

    return ref
        .watch(userSettingsProvider)
        .when(
          data: (settings) => SettingsCard(
            title: t.title,
            trailing: const _PreviewCenterLink(),
            children: [
              const NotificationPrefsMatrix(),
              SettingsRow(
                label: t.weeklyDigest,
                description: t.weeklyDigestDesc,
                hasDivider: false,
                control: SettingsToggle(
                  isOn: settings.weeklyDigest,
                  onChanged: (v) => ref
                      .read(userSettingsProvider.notifier)
                      .save(settings.copyWith(weeklyDigest: v)),
                ),
              ),
            ],
          ),
          loading: () => const SettingsLoadingCard(),
          error: (_, _) => const SettingsErrorCard(),
        );
  }
}

/// The per-category push/email matrix on its own: the column headers and one
/// row of two switches per category, saved through the settings autosave.
///
/// Public through `settings/integration/widgets.dart` because the bell's
/// dropdown opens the same matrix as its second panel (mockup `NotifSettings`)
/// — one matrix, so the two can never disagree about what a switch means.
/// Draws nothing until the settings have loaded, and nothing over a failed
/// read: a switch drawn off over an unknown value would be a claim.
class NotificationPrefsMatrix extends ConsumerWidget {
  const NotificationPrefsMatrix({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.notifications;
    final settings = ref.watch(userSettingsProvider).value;

    if (settings == null) return const SizedBox.shrink();

    final n = settings.notifications;

    // (label, desc, current channels, channels -> updated prefs).
    final types =
        <
          (
            String,
            String,
            ChannelPrefs,
            NotificationPrefs Function(ChannelPrefs),
          )
        >[
          (
            t.types.yourMove.label,
            t.types.yourMove.desc,
            n.yourMove,
            (c) => n.copyWith(yourMove: c),
          ),
          (
            t.types.friendChallenges.label,
            t.types.friendChallenges.desc,
            n.friendChallenges,
            (c) => n.copyWith(friendChallenges: c),
          ),
          (
            t.types.friendsSocial.label,
            t.types.friendsSocial.desc,
            n.friendsSocial,
            (c) => n.copyWith(friendsSocial: c),
          ),
          (
            t.types.tournamentStarting.label,
            t.types.tournamentStarting.desc,
            n.tournamentStarting,
            (c) => n.copyWith(tournamentStarting: c),
          ),
          (
            t.types.pairings.label,
            t.types.pairings.desc,
            n.pairings,
            (c) => n.copyWith(pairings: c),
          ),
          (
            t.types.stakeSettled.label,
            t.types.stakeSettled.desc,
            n.stakeSettled,
            (c) => n.copyWith(stakeSettled: c),
          ),
          (
            t.types.depositsWithdrawals.label,
            t.types.depositsWithdrawals.desc,
            n.depositsWithdrawals,
            (c) => n.copyWith(depositsWithdrawals: c),
          ),
          (
            t.types.tribunal.label,
            t.types.tribunal.desc,
            n.tribunal,
            (c) => n.copyWith(tribunal: c),
          ),
        ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _ColumnHeaders(push: t.push, email: t.email),
        ...types.map(
          (type) => _MatrixRow(
            label: type.$1,
            description: type.$2,
            channels: type.$3,
            onChanged: (channels) => ref
                .read(userSettingsProvider.notifier)
                .save(settings.copyWith(notifications: type.$4(channels))),
          ),
        ),
      ],
    );
  }
}

/// The header's way into the centre this matrix governs (mockup
/// `.st-card-h .hint`, in brand gold).
///
/// The bell in the shell header reaches the same place, so this is not the
/// only door — but it is the one in the hand of somebody who has just decided
/// which notifications they want, and it answers "what will they look like?".
class _PreviewCenterLink extends StatelessWidget {
  const _PreviewCenterLink();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => const NotificationsRoute().go(context),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Text(
          context.t.settings.notifications.previewCenter,
          style: AppText.captionStrong.copyWith(color: Palette.yellow),
        ),
      ),
    );
  }
}

class _ColumnHeaders extends StatelessWidget {
  const _ColumnHeaders({required this.push, required this.email});

  final String push;
  final String email;

  @override
  Widget build(BuildContext context) {
    final style = AppText.label.copyWith(fontSize: 10.5, letterSpacing: .5);

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        children: [
          const Spacer(),
          SizedBox(
            width: _channelColumnWidth,
            child: Text(push.toUpperCase(), textAlign: .center, style: style),
          ),
          SizedBox(
            width: _channelColumnWidth,
            child: Text(email.toUpperCase(), textAlign: .center, style: style),
          ),
        ],
      ),
    );
  }
}

class _MatrixRow extends StatelessWidget {
  const _MatrixRow({
    required this.label,
    required this.description,
    required this.channels,
    required this.onChanged,
  });

  final String label;
  final String description;
  final ChannelPrefs channels;
  final ValueChanged<ChannelPrefs> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(label, style: AppText.bodyStrong),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: _channelColumnWidth,
            child: Center(
              child: SettingsToggle(
                isOn: channels.push,
                onChanged: (v) => onChanged(channels.copyWith(push: v)),
              ),
            ),
          ),
          SizedBox(
            width: _channelColumnWidth,
            child: Center(
              child: SettingsToggle(
                isOn: channels.email,
                onChanged: (v) => onChanged(channels.copyWith(email: v)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
