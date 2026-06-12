import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

class NotificationsCard extends ConsumerWidget {
  const NotificationsCard({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsControllerProvider);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height - 100,
      ),
      child: DropdownCard(
        width: 384,
        title: context.t.notifications.notificationsCard.title,
        trailing: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Palette.yellow,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: .shrinkWrap,
            textStyle: AppText.captionStrong,
          ),
          child: Text(context.t.notifications.notificationsCard.clearAll),
          onPressed: () =>
              ref.read(notificationsControllerProvider.notifier).clearAll(),
        ),
        child: notificationsAsync.maybeWhen(
          data: (notifications) => notifications.isNotEmpty
              ? Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: notifications.length,
                    itemBuilder: (context, index) => NotificationTile.create(
                      notification: notifications[index],
                    ),
                  ),
                )
              : const _EmptyText(),
          loading: () => const _Loading(),
          orElse: () => const _EmptyText(),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 100,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Text(
        context.t.notifications.notificationsCard.empty,
        textAlign: TextAlign.center,
        style: AppText.captionMedium,
      ),
    );
  }
}
