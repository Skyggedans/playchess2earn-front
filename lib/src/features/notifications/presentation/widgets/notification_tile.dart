import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

abstract class NotificationTile extends HookConsumerWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.color,
    this.hasFooter = true,
  });

  factory NotificationTile.create({
    required Notification notification,
    required Color color,
  }) {
    return switch (notification.type) {
      .inviteToGame => _InviteToGameNotificationTile(
        notification: notification,
        color: color,
      ),
      .gameAccepted => _GameAcceptedNotificationTile(
        notification: notification,
        color: color,
      ),
    };
  }

  final Notification notification;
  final Color color;
  final bool hasFooter;

  Widget buildContent(BuildContext context, Notification notification);

  Widget buildFooter(BuildContext context, Notification notification) =>
      const SizedBox.shrink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isHovered = useState(false);

    return MouseRegion(
      onEnter: (event) => isHovered.value = true,
      onExit: (event) => isHovered.value = false,
      child: Stack(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: color),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: buildContent(context, notification),
                ),
                if (hasFooter) ...[
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: buildFooter(context, notification),
                  ),
                ],
              ],
            ),
          ),
          if (isHovered.value)
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: const Icon(Icons.close),
                style: context.theme.iconButtonTheme.style!.copyWith(
                  iconColor: const WidgetStatePropertyAll(Colors.white),
                ),
                onPressed: () {
                  ref
                      .read(notificationsControllerProvider.notifier)
                      .delete(notification);

                  Navigator.of(context).pop();
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _InviteToGameNotificationTile extends NotificationTile {
  const _InviteToGameNotificationTile({
    required super.notification,
    required super.color,
  });

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      children: [
        Row(
          children: [
            UserTag(user: notification.fromUser!),
            const Spacer8(),
            Text(context.t.notifications.notificationTile.invited),
          ],
        ),
      ],
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(notification: notification);
  }
}

class _GameAcceptedNotificationTile extends NotificationTile {
  const _GameAcceptedNotificationTile({
    required super.notification,
    required super.color,
  });

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      children: [
        Row(
          children: [
            UserTag(user: notification.fromUser!),
            const Spacer8(),
            Text(
              context.t.notifications.notificationTile.accepted,
              style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
            ),
          ],
        ),
        const Spacer8(),
        Row(children: [GameTag(game: notification.lobbyGame!)]),
      ],
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(notification: notification);
  }
}

class _NotificationFooter extends ConsumerWidget {
  const _NotificationFooter({required this.notification});

  final Notification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Text(
          '${DateFormat.E().format(notification.createdAt)} ${DateFormat.Hm().format(notification.createdAt)}',
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.grey),
        ),
        const Spacer(),
        TextButton.icon(
          icon: Icon(Icons.check, color: context.appColors.okColor),
          label: Text(context.t.common.accept),
          onPressed: () async {
            await ref
                .read(notificationsControllerProvider.notifier)
                .accept(notification);

            final gameId = notification.lobbyGame?.id;

            if (context.mounted) {
              if (gameId != null) context.go('/$gameId');

              Navigator.of(context).pop();
            }
          },
        ),
        TextButton.icon(
          icon: Icon(Icons.close, color: context.colorSchemeError),
          label: Text(context.t.common.decline),
          onPressed: () {
            ref
                .read(notificationsControllerProvider.notifier)
                .decline(notification);

            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
