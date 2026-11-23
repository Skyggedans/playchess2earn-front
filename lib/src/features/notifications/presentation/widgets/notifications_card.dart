import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_header.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_list.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The header bell's dropdown (`.nf-menu`).
///
/// Chrome only: the header and the feed are [NotificationsHeader] and
/// [NotificationsList], shared verbatim with the full-screen page so the two
/// surfaces cannot drift apart. The gear swaps the feed for a second panel,
/// the push/email matrix from Settings (mockup `NotifSettings`), and back.
class NotificationsCard extends HookConsumerWidget {
  const NotificationsCard({super.key, required this.onOpenSettings});

  /// Where the full settings page lives.
  ///
  /// The card draws in the bell's overlay, which is mounted in the root view
  /// outside the shell's inherited widgets (Flutter 3.44) — no [GoRouter] to
  /// ask, so the page that owns the bell supplies the way there.
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.notifications.notificationsCard;
    final isSettingsOpen = useState(false);

    // Anything the row does that draws over the page — following a link,
    // opening Settings — has to take the overlay down with it, or the user
    // lands on the new screen with the dropdown still hanging over it. A row
    // can finish after the card is already gone — its barrier closed it while
    // an accept was still out — and then there is nothing left to close.
    void closeDropdown() {
      if (context.mounted) Navigator.of(context).pop();
    }

    void openSettingsPage() {
      closeDropdown();
      onOpenSettings();
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height - 100,
      ),
      child: DropdownCard(
        width: 404,
        child: isSettingsOpen.value
            ? _SettingsPanel(
                onBack: () => isSettingsOpen.value = false,
                onOpenSettingsPage: openSettingsPage,
              )
            : Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  NotificationsHeader(
                    onNavigated: closeDropdown,
                    onOpenSettings: () => isSettingsOpen.value = true,
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      child: NotificationsList(onNavigated: closeDropdown),
                    ),
                  ),
                  const Divider(height: 17, color: Palette.line),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.yellow,
                      textStyle: AppText.captionStrong,
                    ),
                    onPressed: openSettingsPage,
                    child: Text(t.allSettings),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The dropdown's second panel: "‹ Notification settings", the matrix, and a
/// note pointing at the settings that only the full page holds.
class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({
    required this.onBack,
    required this.onOpenSettingsPage,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenSettingsPage;

  @override
  Widget build(BuildContext context) {
    final t = context.t.notifications.settingsPanel;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 6, 6),
          child: Row(
            spacing: 4,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, size: 20),
                color: Palette.inkDim,
                tooltip: t.back,
                visualDensity: .compact,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
                onPressed: onBack,
              ),
              Expanded(
                child: Text(
                  t.title,
                  style: AppText.menuTitle,
                  overflow: .ellipsis,
                ),
              ),
            ],
          ),
        ),
        const Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: NotificationPrefsMatrix(),
          ),
        ),
        const Divider(height: 17, color: Palette.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
          child: Wrap(
            spacing: 4,
            crossAxisAlignment: .center,
            children: [
              Text(t.note, style: AppText.captionFaint),
              InkWell(
                borderRadius: AppRadii.brSm,
                onTap: onOpenSettingsPage,
                child: Text(
                  t.moreLink,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
