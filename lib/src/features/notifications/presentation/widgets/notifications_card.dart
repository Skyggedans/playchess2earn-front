import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_tile.dart';

class NotificationsCard extends ConsumerWidget {
  const NotificationsCard({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsControllerProvider);

    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: 100,
        maxHeight: MediaQuery.of(context).size.height - 100,
        maxWidth: 400,
      ),
      child: Card(
        clipBehavior: .antiAlias,
        color: context.appColors.backgroundSwatch.shade600,
        elevation: 6,
        shadowColor: Colors.black,
        child: Column(
          mainAxisSize: .min,
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisSize: .max,
                mainAxisAlignment: .spaceBetween,
                children: [
                  Text(
                    context.t.notifications.notificationsCard.title,
                    style: context.bodyLargeTextStyle!.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  TextButton(
                    child: Text(
                      context.t.notifications.notificationsCard.clearAll,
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
                  ? Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: notifications.length,
                        itemBuilder: (context, index) =>
                            NotificationTile.create(
                              notification: notifications[index],
                              color: index % 2 == 0
                                  ? context.appColors.backgroundSwatch.shade700
                                  : context.appColors.backgroundSwatch.shade800,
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
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildEmptyText(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Center(
        child: Text(
          context.t.notifications.notificationsCard.empty,
          style: context.bodyMediumTextStyle!.copyWith(color: Colors.grey),
        ),
      ),
    );
  }
}
