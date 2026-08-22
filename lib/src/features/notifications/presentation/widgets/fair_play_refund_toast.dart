import 'package:flutter/material.dart' hide Notification;
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';

/// The mockup's refund toast: money arriving unannounced, announced.
///
/// A fair-play refund lands weeks after a game the player had written off, for
/// a case that was never theirs and that they were never told about. Every
/// other surface either waits to be opened (the bell) or has to be gone looking
/// for (the history card), and an e-mail is read somewhere else entirely. This
/// is the one that reaches somebody who is simply playing.
///
/// Shown once and dismissed for good: closing it marks the notification read,
/// which is what makes it stop — so it survives a reload if they never saw it,
/// and never comes back after they did.
class FairPlayRefundToast extends ConsumerWidget {
  const FairPlayRefundToast({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.notifications.fairPlayToast;
    final refund = ref
        .watch(notificationsControllerProvider)
        .value
        ?.where((n) => n.type == .fairPlayRefundPaid && !n.read)
        .firstOrNull;

    if (refund == null) return const SizedBox.shrink();

    return Align(
      alignment: .bottomRight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: _Card(notification: refund, title: t.title, cta: t.cta),
        ),
      ),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({
    required this.notification,
    required this.title,
    required this.cta,
  });

  final Notification notification;
  final String title;
  final String cta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void dismiss() => ref
        .read(notificationsControllerProvider.notifier)
        .markRead(notification);

    final link = notification.link;

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.green.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: .center,
              decoration: const BoxDecoration(
                color: Palette.greenFill16,
                borderRadius: BorderRadius.all(Radius.circular(9)),
              ),
              child: const Icon(
                Icons.savings_outlined,
                size: 18,
                color: Palette.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(title, style: AppText.bodyStrong.copyWith(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(
                    notification.message.orEmpty,
                    style: AppText.caption.copyWith(fontSize: 13, height: 1.45),
                  ),
                  // Only when the server composed one. A refund whose game has
                  // gone would otherwise offer a link to nowhere.
                  ?switch (link) {
                    final path? => Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: GestureDetector(
                        onTap: () {
                          dismiss();
                          context.go(path);
                        },
                        child: Text(
                          cta,
                          style: AppText.captionStrong.copyWith(
                            color: Palette.yellow,
                          ),
                        ),
                      ),
                    ),
                    _ => null,
                  },
                ],
              ),
            ),
            // A bare gesture rather than an IconButton: the kit's buttons
            // carry a 48px tap target, which on a toast this size pushes the
            // copy into a second column.
            GestureDetector(
              onTap: dismiss,
              child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.close, size: 17, color: Palette.inkDim),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on String? {
  String get orEmpty => this ?? '';
}
