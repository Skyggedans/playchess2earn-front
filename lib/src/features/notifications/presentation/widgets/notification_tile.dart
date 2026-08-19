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
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

abstract class NotificationTile extends ConsumerWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    this._hasFooter = true,
  });

  factory NotificationTile.create({required Notification notification}) {
    return switch (notification.type) {
      .inviteToGame => _InviteToGameNotificationTile(
        notification: notification,
      ),
      .gameAccepted => _GameAcceptedNotificationTile(
        notification: notification,
      ),
      .gameDeclined => _GameDeclinedNotificationTile(
        notification: notification,
      ),
      .friendshipRequested => _FriendshipRequestedNotificationTile(
        notification: notification,
      ),
      .friendshipAccepted => _FriendshipAcceptedNotificationTile(
        notification: notification,
      ),
      .friendshipRemoved => _FriendshipRemovedNotificationTile(
        notification: notification,
      ),
      .friendshipDeclined => _FriendshipDeclinedNotificationTile(
        notification: notification,
      ),
      .followed => _FollowedNotificationTile(notification: notification),
      .autoWithdrawalFiled ||
      .autoWithdrawalApproved ||
      .autoWithdrawalPaused ||
      .tournamentGameReady ||
      .tournamentPrizeWon ||
      .tribunalVerdict ||
      .tribunalCaseOpened ||
      .unknown => _InfoNotificationTile(notification: notification),
    };
  }

  final Notification notification;
  final bool _hasFooter;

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
                if (_hasFooter)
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
  const _CloseButton(this._notification);

  final Notification _notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        hoverColor: Palette.navy4,
        onTap: () => ref
            .read(notificationsControllerProvider.notifier)
            .delete(_notification),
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
  const _SenderRow({required this._notification, required this._action});

  final Notification _notification;
  final String _action;

  @override
  Widget build(BuildContext context) {
    final sender = _notification.fromUser!;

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
                Text(_action, style: AppText.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({required this._notification});

  final Notification _notification;

  @override
  Widget build(BuildContext context) {
    final game = _notification.lobbyGame!;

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

class _GameDeclinedNotificationTile extends NotificationTile {
  const _GameDeclinedNotificationTile({required super.notification})
    : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        _SenderRow(
          notification: notification,
          action: context.t.notifications.notificationTile.gameDeclined,
        ),
        if (notification.lobbyGame != null)
          _GameRow(notification: notification),
      ],
    );
  }
}

class _FriendshipRequestedNotificationTile extends NotificationTile {
  const _FriendshipRequestedNotificationTile({required super.notification});

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendRequested,
    );
  }

  @override
  Widget buildFooter(BuildContext context, Notification notification) {
    return _NotificationFooter(notification: notification);
  }
}

class _FriendshipAcceptedNotificationTile extends NotificationTile {
  const _FriendshipAcceptedNotificationTile({required super.notification})
    : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendAccepted,
    );
  }
}

class _FriendshipRemovedNotificationTile extends NotificationTile {
  const _FriendshipRemovedNotificationTile({required super.notification})
    : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendRemoved,
    );
  }
}

class _FriendshipDeclinedNotificationTile extends NotificationTile {
  const _FriendshipDeclinedNotificationTile({required super.notification})
    : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.friendDeclined,
    );
  }
}

class _FollowedNotificationTile extends NotificationTile {
  const _FollowedNotificationTile({required super.notification})
    : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return _SenderRow(
      notification: notification,
      action: context.t.notifications.notificationTile.followed,
    );
  }
}

/// A generic, non-actionable tile for a notification whose type carries no
/// bespoke treatment yet — the tournament, Tribunal and auto-withdrawal
/// types, and the [NotificationType.unknown] fallback for a type this build
/// doesn't recognise at all. The server composes [Notification.message] as
/// human-readable text for every one of these, so this tile leans on that
/// instead of per-type copy; a genuinely unknown type still renders whatever
/// message it carried rather than showing nothing.
class _InfoNotificationTile extends NotificationTile {
  const _InfoNotificationTile({required super.notification})
    : super(hasFooter: false);

  @override
  Widget buildContent(BuildContext context, Notification notification) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 11,
      children: [
        Text(_labelFor(context, notification.type), style: AppText.bodyBold),
        if (notification.message != null)
          Text(notification.message!, style: AppText.body),
        if (notification.lobbyGame != null)
          _GameRow(notification: notification),
      ],
    );
  }

  String _labelFor(BuildContext context, NotificationType type) {
    final t = context.t.notifications.notificationTile;

    return switch (type) {
      .autoWithdrawalFiled => t.autoWithdrawalFiled,
      .autoWithdrawalApproved => t.autoWithdrawalApproved,
      .autoWithdrawalPaused => t.autoWithdrawalPaused,
      .tournamentGameReady => t.tournamentGameReady,
      .tournamentPrizeWon => t.tournamentPrizeWon,
      .tribunalVerdict => t.tribunalVerdict,
      .tribunalCaseOpened => t.tribunalCaseOpened,
      _ => t.unknown,
    };
  }
}

class _NotificationFooter extends ConsumerWidget {
  const _NotificationFooter({required this._notification});

  final Notification _notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        Text(
          '${DateFormat.E().format(_notification.createdAt)} ${DateFormat.Hm().format(_notification.createdAt)}',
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
                .accept(_notification);

            final gameId = _notification.lobbyGame?.id;

            if (context.mounted && gameId != null) {
              context.go('/$gameId');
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
              .decline(_notification),
        ),
      ],
    );
  }
}

class _FooterAction extends StatelessWidget {
  const _FooterAction({
    required this._icon,
    required this._label,
    required this._color,
    required this._onPressed,
  });

  final IconData _icon;
  final String _label;
  final Color _color;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: _color,
        textStyle: AppText.actionStrong,
      ),
      icon: Icon(_icon, size: 16, color: _color),
      label: Text(_label),
      onPressed: _onPressed,
    );
  }
}
