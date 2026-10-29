import 'package:flutter/material.dart' hide Notification;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_header.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_list.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The header bell's dropdown (`.nf-menu`).
///
/// Chrome only: the header and the feed are [NotificationsHeader] and
/// [NotificationsList], shared verbatim with the full-screen page so the two
/// surfaces cannot drift apart.
class NotificationsCard extends ConsumerWidget {
  const NotificationsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.notifications.notificationsCard;

    // Anything the row does that draws over the page — following a link,
    // opening Settings — has to take the overlay down with it, or the user
    // lands on the new screen with the dropdown still hanging over it. A row
    // can finish after the card is already gone — its barrier closed it while
    // an accept was still out — and then there is nothing left to close.
    void closeDropdown() {
      if (context.mounted) Navigator.of(context).pop();
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height - 100,
      ),
      child: DropdownCard(
        width: 404,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            NotificationsHeader(onNavigated: closeDropdown),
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
              onPressed: () {
                context.go('/settings/notifications');
                closeDropdown();
              },
              child: Text(t.allSettings),
            ),
          ],
        ),
      ),
    );
  }
}
