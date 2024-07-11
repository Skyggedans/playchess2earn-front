import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/user/user.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/notifications.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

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
      NotificationType.inviteToGame => _InviteToGameNotificationTile(
          notification: notification,
          color: color,
        ),
      NotificationType.gameAccepted => _GameAcceptedNotificationTile(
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
            decoration: BoxDecoration(
              color: color,
            ),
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
                  iconColor: const MaterialStatePropertyAll(Colors.white),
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
    super.key,
    required super.notification,
    required super.color,
  });

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      children: [
        Row(children: [
          UserTag(
            user: notification.fromUser!,
          ),
          const Spacer8(),
          Text(context.l10n.notificationTile_invited),
        ]),
      ],
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(
      notification: notification,
    );
  }
}

class _GameAcceptedNotificationTile extends NotificationTile {
  const _GameAcceptedNotificationTile({
    super.key,
    required super.notification,
    required super.color,
  });

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      children: [
        Row(
          children: [
            UserTag(
              user: notification.fromUser!,
            ),
            const Spacer8(),
            Text(
              context.l10n.notificationTile_accepted,
              style: context.bodyMediumTextStyle!.copyWith(
                color: Colors.white,
              ),
            ),
          ],
        ),
        const Spacer8(),
        Row(
          children: [
            GameTag(
              game: notification.lobbyGame!,
            ),
          ],
        )
      ],
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(
      notification: notification,
    );
  }
}

class _NotificationFooter extends ConsumerWidget {
  const _NotificationFooter({
    super.key,
    required this.notification,
  });

  final Notification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Text(
          '${DateFormat.E().format(notification.createdAt)} ${DateFormat.Hm().format(notification.createdAt)}',
          style: context.bodyMediumTextStyle!.copyWith(
            color: Colors.grey,
          ),
        ),
        const Spacer(),
        TextButton.icon(
          icon: Icon(
            Icons.check,
            color: context.appColors.okColor,
          ),
          label: Text(context.l10n.accept),
          onPressed: () {
            ref
                .read(notificationsControllerProvider.notifier)
                .accept(notification);

            Navigator.of(context).pop();
          },
        ),
        TextButton.icon(
          icon: Icon(
            Icons.close,
            color: context.colorSchemeError,
          ),
          label: Text(context.l10n.decline),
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
