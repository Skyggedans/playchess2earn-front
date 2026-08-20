import 'package:flutter/material.dart' hide Notification;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_header.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_list.dart';

/// The notification centre as a screen (`/notifications`).
///
/// The bell's 404px dropdown used to be the only surface, at every width — on a
/// 390px phone it was wider than the viewport it was drawn over. On compact
/// windows the bell comes here instead.
///
/// A body, not a `Scaffold`: the app bar and background come from
/// `MainScaffold`, as they do for every other routed page.
///
/// [NotificationsList] is passed no `onNavigated` on purpose. On the dropdown
/// that callback closes the overlay; here there is no overlay, and popping
/// would take this page down along with the navigation that just happened.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                18,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [NotificationsHeader(), NotificationsList()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
