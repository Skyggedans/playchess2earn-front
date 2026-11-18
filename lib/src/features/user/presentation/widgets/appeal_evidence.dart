import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';

/// The appeal form's evidence section (the mockup's `fpb-drop` and
/// `fpb-files`): a label, what may be attached, the add control, the chosen
/// files, and why any picked file was left out.
///
/// Stateless: the form owns the list, because it is the form that sends it
/// with the appeal. While the appeal is being sent, [progress] carries how
/// much of each file has gone, and nothing can be added or removed.
class AppealEvidenceField extends StatelessWidget {
  const AppealEvidenceField({
    super.key,
    required this.files,
    required this.rejections,
    required this.onAdd,
    required this.onRemove,
    this.progress,
  });

  final List<AppealEvidenceFile> files;
  final List<AppealEvidenceRejection> rejections;

  /// Null while the appeal is being sent.
  final VoidCallback? onAdd;
  final ValueChanged<int> onRemove;

  /// The share of each file sent so far, or null before sending starts.
  final List<double>? progress;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.form;
    final isSending = progress != null;
    final isFull = files.length >= appealMaxFiles;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.evidenceLabel, style: AppText.fieldLabel),
        const SizedBox(height: 6),
        Text(
          t.evidenceHint(max: appealMaxFiles, mb: _maxMb),
          style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
        ),
        const SizedBox(height: 10),
        _DropButton(
          key: E2eKeys.appealAttachFiles,
          label: t.drop,
          onTap: isSending || isFull ? null : onAdd,
        ),
        if (files.isNotEmpty) const SizedBox(height: 12),
        Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            for (final (index, file) in files.indexed)
              AppealFileRow(
                name: file.name,
                sizeBytes: file.sizeBytes,
                progress: progress?.elementAtOrNull(index),
                onRemove: isSending ? null : () => onRemove(index),
              ),
          ],
        ),
        for (final rejection in rejections)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _rejectionText(context, rejection),
              style: AppText.captionStrong.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: Palette.red,
              ),
            ),
          ),
      ],
    );
  }
}

String _rejectionText(BuildContext context, AppealEvidenceRejection rejection) {
  final t = context.t.user.lockout.appeal.form;
  final name = rejection.name;

  return switch (rejection.reason) {
    .empty => t.emptyFile(name: name),
    .tooLarge => t.tooLarge(name: name, mb: _maxMb),
    .wrongType => t.wrongType(name: name),
    .tooMany => t.tooMany(name: name, max: appealMaxFiles),
  };
}

const int _maxMb = appealMaxFileBytes ~/ (1024 * 1024);

/// The add control: a wide bordered button with an upload icon.
class _DropButton extends StatelessWidget {
  const _DropButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    final color = isEnabled ? Palette.inkDim : Palette.inkFaint;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.brMd,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.lineStrong, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: .center,
            children: [
              Icon(Icons.upload_file_outlined, size: 18, color: color),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  textAlign: .center,
                  style: AppText.captionStrong.copyWith(
                    fontSize: 13,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One file (the mockup's `fpb-file`): its name and size, a remove control
/// while it can still be removed, and a bar while it is being sent.
class AppealFileRow extends StatelessWidget {
  const AppealFileRow({
    super.key,
    required this.name,
    required this.sizeBytes,
    this.progress,
    this.onRemove,
    this.error,
  });

  final String name;
  final int sizeBytes;

  /// 0 to 1 while sending; null when nothing is being sent.
  final double? progress;
  final VoidCallback? onRemove;

  /// Said under the row when this file did not go.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.appeal.form;
    final sent = progress;
    final message = error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: message == null ? Palette.line : Palette.red),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.insert_drive_file_outlined,
                size: 15,
                color: Palette.inkDim,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.bodyStrong.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                appealFileSize(context, sizeBytes),
                style: AppText.captionFaint.copyWith(fontSize: 12),
              ),
              if (onRemove case final remove?)
                IconButton(
                  tooltip: t.remove(name: name),
                  onPressed: remove,
                  visualDensity: .compact,
                  icon: const Icon(
                    Icons.close,
                    size: 14,
                    color: Palette.inkDim,
                  ),
                ),
            ],
          ),
          if (sent != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                value: sent,
                minHeight: 3,
                color: Palette.yellow,
                backgroundColor: Palette.line,
              ),
            ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                message,
                style: AppText.captionStrong.copyWith(
                  fontSize: 12,
                  color: Palette.red,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A file size as people read one: KB under a megabyte, MB with one decimal
/// above it.
String appealFileSize(BuildContext context, int bytes) {
  final t = context.t.user.lockout.appeal.form;

  if (bytes < 1024 * 1024) {
    return t.sizeKb(value: (bytes / 1024).ceil());
  }

  return t.sizeMb(value: (bytes / (1024 * 1024)).toStringAsFixed(1));
}

/// "Your files" on a filed appeal: what the server holds, and — while the
/// appeal is still open and has room — a way to add more, each file sent as
/// soon as it is picked, with its own bar.
///
/// This is also where a file that failed to go up with the appeal is
/// reported, by name, so it can be added again: the form that held it was
/// replaced by this screen the moment the appeal was filed.
class AppealFilesCard extends HookConsumerWidget {
  const AppealFilesCard({
    super.key,
    required this.appealCaseId,
    required this.isOpen,
  });

  final int appealCaseId;

  /// Whether the appeal still takes files: it is in front of the panel.
  final bool isOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.appeal.review;
    final attachments = ref.watch(appealAttachmentsProvider(appealCaseId));
    final failures = ref.watch(appealUploadFailuresProvider(appealCaseId));
    final pending = useState<List<_PendingFile>>(const []);
    final rejections = useState<List<AppealEvidenceRejection>>(const []);

    final held = attachments.value;
    final isSending = pending.value.any(
      (entry) => !entry.isDone && entry.error == null,
    );

    Future<void> add() async {
      final picked = await ref.read(appealEvidencePickerProvider).pick();

      if (picked.isEmpty || !context.mounted) return;

      final selection = checkAppealEvidence(
        picked,
        alreadyChosen: held?.attachments.length ?? 0,
        maxFiles: held?.maxFiles ?? appealMaxFiles,
        maxFileBytes: held?.maxFileBytes ?? appealMaxFileBytes,
      );

      rejections.value = selection.rejected;
      pending.value = [
        for (final file in selection.accepted) _PendingFile(file: file),
      ];

      for (final (index, file) in selection.accepted.indexed) {
        void update(_PendingFile Function(_PendingFile) change) {
          if (!context.mounted) return;

          pending.value = [
            for (final (i, entry) in pending.value.indexed)
              i == index ? change(entry) : entry,
          ];
        }

        try {
          await ref
              .read(tribunalActionsProvider.notifier)
              .addAppealEvidence(
                appealCaseId: appealCaseId,
                file: file,
                onProgress: (sent) => update((entry) => entry.sent(sent)),
              );

          update((entry) => entry.done());
        } on Object {
          update((entry) => entry.failed(t.filesAddFailed(name: file.name)));
        }
      }

      if (context.mounted) {
        pending.value = pending.value
            .where((entry) => entry.error != null)
            .toList();
      }
    }

    final hasRoom = held?.hasRoom ?? false;

    return PfCard(
      title: t.filesTitle,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          if (failures.isNotEmpty)
            Text(
              t.filesFailed(names: failures.join(', ')),
              style: AppText.captionStrong.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: Palette.red,
              ),
            ),
          ...attachments.when(
            loading: () => [const PfCardSpinner()],
            error: (_, _) => [PfMuted(t.filesCantLoad)],
            data: (files) => [
              if (files.attachments.isEmpty && pending.value.isEmpty)
                PfMuted(t.filesEmpty),
              for (final file in files.attachments)
                AppealFileRow(
                  name: file.fileName ?? '#${file.id}',
                  sizeBytes: file.sizeBytes,
                ),
            ],
          ),
          for (final entry in pending.value.where((entry) => !entry.isDone))
            AppealFileRow(
              name: entry.file.name,
              sizeBytes: entry.file.sizeBytes,
              progress: entry.error == null ? entry.progress : null,
              error: entry.error,
            ),
          for (final rejection in rejections.value)
            Text(
              _rejectionText(context, rejection),
              style: AppText.captionStrong.copyWith(
                fontSize: 12.5,
                height: 1.5,
                color: Palette.red,
              ),
            ),
          Text(
            t.filesPrivate,
            style: AppText.captionFaint.copyWith(fontSize: 12.5, height: 1.5),
          ),
          if (isOpen && hasRoom)
            Align(
              alignment: .centerLeft,
              child: GhostButton(
                key: E2eKeys.appealAttachFiles,
                onPressed: isSending ? null : add,
                child: Text(t.filesAdd, style: AppText.actionStrong),
              ),
            ),
        ],
      ),
    );
  }
}

/// A file being added to a filed appeal, and how far it has got.
class _PendingFile {
  const _PendingFile({
    required this.file,
    this.progress = 0,
    this.isDone = false,
    this.error,
  });

  final AppealEvidenceFile file;
  final double progress;
  final bool isDone;
  final String? error;

  _PendingFile sent(double share) =>
      _PendingFile(file: file, progress: share, isDone: isDone, error: error);

  _PendingFile done() => _PendingFile(file: file, progress: 1, isDone: true);

  _PendingFile failed(String message) =>
      _PendingFile(file: file, progress: progress, error: message);
}
