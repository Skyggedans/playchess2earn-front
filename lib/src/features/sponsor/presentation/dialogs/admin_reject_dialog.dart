import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';

/// The longest reason or note the server accepts.
const adminRejectMaxLength = 400;

/// Asks a reviewer why they are sending something back.
///
/// Returns what was typed (possibly empty) once they confirm, and null if they
/// close the dialog: cancelling and confirming with nothing typed are different
/// answers, and only the second one rejects.
Future<String?> showAdminRejectDialog(
  BuildContext context, {
  required String label,
}) => showDialog<String>(
  context: context,
  builder: (_) => AdminRejectDialog(label: label),
);

/// One free-text field and a Reject button. The label says who reads what is
/// typed: the audit log for a brand, the brand itself for a quiz.
class AdminRejectDialog extends HookWidget {
  const AdminRejectDialog({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.admin;
    final text = useTextEditingController();

    return AlertDialog(
      content: SizedBox(
        width: 440,
        child: TextField(
          key: E2eKeys.adminSponsorsRejectText,
          controller: text,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: adminRejectMaxLength,
          decoration: InputDecoration(labelText: label),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        GoldButton(
          key: E2eKeys.adminSponsorsRejectConfirm,
          onPressed: () => Navigator.of(context).pop(text.text.trim()),
          child: Text(t.brands.reject),
        ),
      ],
    );
  }
}
