import 'package:flutter/material.dart' hide Notification;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

abstract class NotificationTile extends ConsumerWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    this.hasFooter = true,
  });

  factory NotificationTile.create({required Notification notification}) {
    return switch (notification.type) {
      .inviteToGame => _InviteToGameNotificationTile(
        notification: notification,
      ),
      .gameAccepted => _GameAcceptedNotificationTile(
        notification: notification,
      ),
    };
  }

  final Notification notification;
  final bool hasFooter;

  Widget buildContent(BuildContext context, Notification notification);

  Widget buildFooter(BuildContext context, Notification notification) =>
      const SizedBox.shrink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Palette.line),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 11,
              children: [
                buildContent(context, notification),
                if (hasFooter)
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Palette.line)),
                    ),
                    padding: const EdgeInsets.only(top: 11),
                    child: buildFooter(context, notification),
                  ),
              ],
            ),
          ),
          Positioned(top: 8, right: 8, child: _CloseButton(notification)),
        ],
      ),
    );
  }
}

class _CloseButton extends ConsumerWidget {
  const _CloseButton(this.notification);

  final Notification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        hoverColor: Palette.navy4,
        onTap: () => ref
            .read(notificationsControllerProvider.notifier)
            .delete(notification),
        child: const SizedBox(
          width: 22,
          height: 22,
          child: Icon(Icons.close, size: 13, color: Palette.inkDim),
        ),
      ),
    );
  }
}

class _SenderRow extends StatelessWidget {
  const _SenderRow({required this.notification, required this.action});

  final Notification notification;
  final String action;

  @override
  Widget build(BuildContext context) {
    final sender = notification.fromUser!;

    return Padding(
      padding: const EdgeInsets.only(right: 18),
      child: Row(
        spacing: 10,
        children: [
          TileAvatar(name: sender.nickname, size: 34),
          Expanded(
            child: Wrap(
              spacing: 6,
              crossAxisAlignment: .center,
              children: [
                Text(sender.nickname, style: AppText.bodyBold),
                UserRating(rating: sender.rating ?? 1500),
                Text(action, style: AppText.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({required this.notification});

  final Notification notification;

  @override
  Widget build(BuildContext context) {
    final game = notification.lobbyGame!;

    return Row(
      spacing: 7,
      children: [
        GameVariantAndTimeLimit(game: game),
        const Text('·', style: AppText.bodyDim),
        CoinAmount(amount: formatMoneyNoTrailingZeroes(game.bet), size: 13),
      ],
    );
  }
}

class _InviteToGameNotificationTile extends NotificationTile {
  const _InviteToGameNotificationTile({required super.notification});

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        _SenderRow(
          notification: notification,
          action: context.t.notifications.notificationTile.invited,
        ),
        if (notification.lobbyGame != null)
          _GameRow(notification: notification),
      ],
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(notification: notification);
  }
}

class _GameAcceptedNotificationTile extends NotificationTile {
  const _GameAcceptedNotificationTile({required super.notification});

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        _SenderRow(
          notification: notification,
          action: context.t.notifications.notificationTile.accepted,
        ),
        if (notification.lobbyGame != null)
          _GameRow(notification: notification),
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
          style: AppText.caption,
        ),
        const Spacer(),
        _FooterAction(
          icon: Icons.check,
          label: context.t.common.accept,
          color: Palette.green,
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
        _FooterAction(
          icon: Icons.close,
          label: context.t.common.decline,
          color: Palette.red,
          onPressed: () => ref
              .read(notificationsControllerProvider.notifier)
              .decline(notification),
        ),
      ],
    );
  }
}

class _FooterAction extends StatelessWidget {
  const _FooterAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: color,
        textStyle: AppText.actionStrong,
      ),
      icon: Icon(icon, size: 16, color: color),
      label: Text(label),
      onPressed: onPressed,
    );
  }
}
