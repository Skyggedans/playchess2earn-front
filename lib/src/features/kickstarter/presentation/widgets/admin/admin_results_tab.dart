import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// Kickstarter's per-tag results: pasted from its referral export, or typed
/// in one tag at a time (EG-875).
class AdminResultsTab extends HookConsumerWidget {
  const AdminResultsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final csv = useTextEditingController();
    final tag = useTextEditingController();
    final pledges = useTextEditingController();
    final amount = useTextEditingController();
    final isBusy = useState(false);
    final results = ref.watch(adminKickstarterResultsProvider);
    final manage = ref.read(manageKickstarterUseCaseProvider);

    Future<void> run(Future<String> Function() action) async {
      isBusy.value = true;

      try {
        final done = await action();

        ref
          ..invalidate(adminKickstarterResultsProvider)
          ..invalidate(adminKickstarterFunnelProvider)
          ..invalidate(adminKickstarterPoolProvider);

        if (context.mounted) AppSnack.of(context).confirm(done);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 14,
      children: [
        SurfaceCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 10,
              children: [
                Text(t.importTitle, style: AppText.h3),
                Text(t.importHint, style: AppText.caption),
                TextField(controller: csv, minLines: 4, maxLines: 12),
                Align(
                  alignment: .centerLeft,
                  child: GoldButton(
                    isBusy: isBusy.value,
                    onPressed: isBusy.value
                        ? null
                        : () => run(() async {
                            final imported = await manage.importResults(
                              csv.text,
                            );

                            return t.imported(n: imported.length);
                          }),
                    child: Text(t.import),
                  ),
                ),
              ],
            ),
          ),
        ),
        SurfaceCard(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 10,
              children: [
                Text(t.manualTitle, style: AppText.h3),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _Field(label: t.tag, controller: tag),
                    _Field(label: t.pledges, controller: pledges),
                    _Field(label: t.amount, controller: amount),
                  ],
                ),
                Align(
                  alignment: .centerLeft,
                  child: GhostButton(
                    onPressed: isBusy.value
                        ? null
                        : () => run(() async {
                            await manage.saveResult(
                              KickstarterTagResult(
                                tag: tag.text.trim().toLowerCase(),
                                pledges: int.tryParse(pledges.text.trim()) ?? 0,
                                amountCents: centsFromDollars(amount.text) ?? 0,
                              ),
                            );

                            return t.saved;
                          }),
                    child: Text(t.save),
                  ),
                ),
              ],
            ),
          ),
        ),
        switch (results) {
          AsyncData(:final value) => Column(
            crossAxisAlignment: .stretch,
            spacing: 4,
            children: [
              for (final result in value)
                Text(
                  '${result.tag}: ${result.pledges} · '
                  '${formatCents(result.amountCents)}'
                  '${result.droppedCents > 0 ? ' · −${formatCents(result.droppedCents)}' : ''}',
                  style: AppText.body,
                ),
            ],
          ),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterResultsProvider),
          ),
          _ => const PfSpinner(),
        },
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label, isDense: true),
      ),
    );
  }
}
