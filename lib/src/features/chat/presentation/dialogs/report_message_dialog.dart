import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';

/// Confirms a report before it opens a Tribunal case.
///
/// The quoted text is shown back because a report is judged on what was said
/// and the reporter should see exactly what they are sending — clicking a flag
/// beside the wrong line is otherwise very easy.
Future<void> showReportMessageDialog(
  BuildContext context, {
  required ChatMessage message,
}) {
  // The dialog mounts in the root view, outside the shell's inherited widgets
  // (Flutter 3.44), so the messenger comes from the context that opens it.
  final messenger = ScaffoldMessenger.of(context);

  return showDialog<void>(
    context: context,
    builder: (_) =>
        _ReportMessageDialog(message: message, messenger: messenger),
  );
}

class _ReportMessageDialog extends HookConsumerWidget {
  const _ReportMessageDialog({required this.message, required this.messenger});

  final ChatMessage message;
  final ScaffoldMessengerState messenger;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.chat.report;
    final reason = useTextEditingController();
    final isBusy = useState(false);

    Future<void> submit() async {
      final id = message.id;

      if (isBusy.value || id == null) return;

      isBusy.value = true;

      try {
        await ref
            .read(reportChatMessageUseCaseProvider)
            .call(messageId: id, reason: reason.text.trim().nullIfEmpty);

        if (!context.mounted) return;

        // Popped on the builder context: the dialog sits on the root navigator
        // while the page behind it is on the shell one.
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(content: Text(l10n.sent)));
      } catch (_) {
        if (!context.mounted) return;

        messenger.showSnackBar(SnackBar(content: Text(l10n.failed)));
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return AlertDialog(
      title: Text(l10n.title),
      content: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Palette.navy1,
              border: Border.all(color: Palette.line),
              borderRadius: AppRadii.brSm,
            ),
            child: Text(
              message.content ?? '',
              style: AppText.caption,
              maxLines: 4,
              overflow: .ellipsis,
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: reason,
            style: AppText.body.copyWith(fontSize: 15, color: Palette.ink),
            decoration: InputDecoration(hintText: l10n.reasonLabel),
            maxLines: 3,
            minLines: 2,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: isBusy.value ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: isBusy.value ? null : submit,
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
