import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';

/// "Message" on somebody's profile.
///
/// A widget rather than an adapter function because it owns three things the
/// profile header should not know about: the open call, the spinner while it is
/// in flight, and the refusal when the recipient's privacy setting does not
/// admit the viewer.
class MessageButton extends HookConsumerWidget {
  const MessageButton({
    super.key,
    required this.userId,
    this.isCompact = false,
  });

  final int? userId;

  /// Icon only, for a list row — the mockup's friend row ends in a bare mail
  /// glyph, where a profile header has the room for a label. The label it
  /// drops becomes the tooltip, so the icon is never unexplained.
  final bool isCompact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.messages;
    final isOpening = useState(false);
    final id = userId;

    Future<void> open() async {
      if (id == null) return;

      isOpening.value = true;

      try {
        final conversation = await ref
            .read(messagesActionsProvider.notifier)
            .open(userId: id);

        if (!context.mounted) return;

        context.go('/messages/${conversation.id}');
      } on MessagesNotAllowedException {
        if (!context.mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.notAllowed)));
      } catch (_) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.cantOpen)));
      } finally {
        if (context.mounted) isOpening.value = false;
      }
    }

    final button = GhostButton(
      onPressed: isOpening.value || id == null ? null : open,
      padding: isCompact
          ? const EdgeInsets.symmetric(horizontal: 11, vertical: 8)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.mail_outline_rounded, size: 16),
          if (!isCompact) ...[
            const SizedBox(width: 8),
            Text(t.message, style: AppText.bodyStrong),
          ],
        ],
      ),
    );

    return isCompact ? Tooltip(message: t.message, child: button) : button;
  }
}
