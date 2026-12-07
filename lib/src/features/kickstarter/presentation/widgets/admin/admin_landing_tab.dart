import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';

/// The landing's editable text (EG-876): the FAQ, the reward tiers and the
/// poll, written as plain text so nothing about the campaign lives in code.
class AdminLandingTab extends ConsumerWidget {
  const AdminLandingTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(adminKickstarterContentProvider);

    return switch (content) {
      AsyncData(:final value) => _ContentForm(content: value),
      AsyncError() => PfError(
        context.t.kickstarter.admin.loadError,
        onRetry: () => ref.invalidate(adminKickstarterContentProvider),
      ),
      _ => const PfSpinner(),
    };
  }
}

class _ContentForm extends HookConsumerWidget {
  const _ContentForm({required this.content});

  final KickstarterContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final faq = useTextEditingController(text: content.faqText ?? '');
    final tiers = useTextEditingController(text: content.tiersText ?? '');
    final question = useTextEditingController(text: content.pollQuestion ?? '');
    final options = useTextEditingController(
      text: content.pollOptionsText ?? '',
    );
    final isPollOpen = useState(content.isPollOpen);
    final isBusy = useState(false);

    Future<void> save() async {
      isBusy.value = true;

      try {
        await ref
            .read(manageKickstarterUseCaseProvider)
            .saveContent(
              KickstarterContent(
                faqText: faq.text,
                tiersText: tiers.text,
                pollQuestion: question.text,
                pollOptionsText: options.text,
                isPollOpen: isPollOpen.value,
              ),
            );

        ref
          ..invalidate(adminKickstarterContentProvider)
          ..invalidate(kickstarterLandingProvider);

        if (context.mounted) AppSnack.of(context).confirm(t.saved);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 12,
          children: [
            _Area(label: t.faqText, controller: faq, lines: 10),
            _Area(label: t.tiersText, controller: tiers, lines: 6),
            _Area(label: t.pollQuestion, controller: question, lines: 1),
            _Area(label: t.pollOptions, controller: options, lines: 4),
            ConsentCheckbox(
              label: t.pollOpen,
              isChecked: isPollOpen.value,
              onChanged: (v) => isPollOpen.value = v,
            ),
            Align(
              alignment: .centerLeft,
              child: GoldButton(
                isBusy: isBusy.value,
                onPressed: isBusy.value ? null : save,
                child: Text(t.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Area extends StatelessWidget {
  const _Area({
    required this.label,
    required this.controller,
    required this.lines,
  });

  final String label;
  final TextEditingController controller;
  final int lines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines * 2,
      decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
    );
  }
}
