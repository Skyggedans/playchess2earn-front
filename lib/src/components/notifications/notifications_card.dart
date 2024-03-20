import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/notifications/notifications.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class NotificationsCard extends ConsumerWidget {
  const NotificationsCard({
    super.key,
    required this.userId,
  });

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsControllerProvider);

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxHeight: 500,
        maxWidth: 400,
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: context.appColors.backgroundSwatch.shade600,
        elevation: 6,
        shadowColor: Colors.black,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n.notificationsCard_title,
                    style: context.bodyLargeTextStyle!.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  TextButton(
                    child: Text(
                      context.l10n.notificationsCard_clearAll,
                      style: context.bodySmallTextStyle,
                    ),
                    onPressed: () async {
                      ref
                          .read(notificationsControllerProvider.notifier)
                          .clearAll();

                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
            const Divider(),
            notificationsAsync.maybeWhen(
              data: (notifications) => notifications.isNotEmpty
                  ? Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: notifications
                              .mapIndexed(
                                (index, notification) =>
                                    NotificationTile.create(
                                  notification: notification,
                                  color: index % 2 == 0
                                      ? context
                                          .appColors.backgroundSwatch.shade700
                                      : context
                                          .appColors.backgroundSwatch.shade800,
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    )
                  : _buildEmptyText(context),
              loading: () => _buildLoading(context),
              orElse: () => _buildEmptyText(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return const SizedBox(
      height: 100,
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildEmptyText(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Center(
        child: Text(
          context.l10n.notificationsCard_empty,
          style: context.bodyMediumTextStyle!.copyWith(
            color: Colors.grey,
          ),
        ),
      ),
    );
  }
}
