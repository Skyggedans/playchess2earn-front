import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';

/// "⬇ Export CSV" in a card header: hands the text [csv] builds to the
/// platform — a download on the web, the share sheet elsewhere — through the
/// same saver the profile's PGN export and the sponsor statement use.
///
/// Nothing is fetched: the file is built from rows already loaded, so it can
/// never disagree with the screen. Disabled while [isEnabled] is false (no
/// rows, or rows still on their way) and while a save is in flight.
class CsvExportButton extends HookConsumerWidget {
  const CsvExportButton({
    super.key,
    required this.label,
    required this.failedLabel,
    required this.filename,
    required this.csv,
    required this.isEnabled,
  });

  final String label;

  /// What a snackbar says when the platform refused the file.
  final String failedLabel;
  final String filename;
  final String Function() csv;
  final bool isEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSaving = useState(false);

    Future<void> export() async {
      // Taken before the await: the tab may be left while the file is saved.
      final save = ref.read(fileSaverProvider);
      final messenger = ScaffoldMessenger.of(context);
      final text = csv();

      isSaving.value = true;

      try {
        await save(filename: filename, text: text, mimeType: 'text/csv');
      } on Object {
        messenger.showSnackBar(SnackBar(content: Text(failedLabel)));
      } finally {
        if (context.mounted) isSaving.value = false;
      }
    }

    return TextButton.icon(
      onPressed: !isEnabled || isSaving.value ? null : export,
      style: TextButton.styleFrom(
        tapTargetSize: .shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: Size.zero,
      ),
      icon: const Icon(Icons.download_rounded, size: 16),
      label: Text(label, style: AppText.captionStrong),
    );
  }
}
