import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/creator_application_validation.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// "I backed on Kickstarter" on the player's own profile (EG-877): link a
/// pledge by a code mailed to the Kickstarter email, then choose whether to
/// appear on the backers wall and under which name.
class KickstarterBackerCard extends ConsumerWidget {
  const KickstarterBackerCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myBackerProvider);

    // Nothing at all until the server answers, and nothing on a server that
    // has no backers endpoint: a profile must not carry a broken card.
    return switch (mine) {
      AsyncData(:final value) when value.isLinked => _Linked(backer: value),
      AsyncData() => const _LinkForm(),
      _ => const SizedBox.shrink(),
    };
  }
}

class _LinkForm extends HookConsumerWidget {
  const _LinkForm();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.backers.card;
    final email = useTextEditingController();
    final code = useTextEditingController();
    final isCodeSent = useState(false);
    final isBusy = useState(false);
    final failure = useState<String?>(null);

    Future<void> run(Future<void> Function() action) async {
      isBusy.value = true;
      failure.value = null;

      try {
        await action();
      } on KickstarterException catch (e) {
        if (context.mounted) failure.value = e.message;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final backer = ref.read(backerUseCaseProvider);

    return SurfaceCard(
      key: E2eKeys.kickstarterBackerCard,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            Text(t.title, style: AppText.h3),
            Text(t.body, style: AppText.bodyDim),
            TextField(
              key: E2eKeys.kickstarterBackerEmail,
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: t.email),
            ),
            if (isCodeSent.value) ...[
              Text(t.codeSent, style: AppText.caption),
              TextField(
                key: E2eKeys.kickstarterBackerCode,
                controller: code,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t.code),
              ),
            ],
            if (failure.value != null)
              Text(
                failure.value!,
                style: AppText.caption.copyWith(color: Palette.red),
              ),
            Align(
              alignment: .centerLeft,
              child: isCodeSent.value
                  ? GoldButton(
                      key: E2eKeys.kickstarterBackerConfirm,
                      isBusy: isBusy.value,
                      onPressed: isBusy.value
                          ? null
                          : () => run(() async {
                              await backer.confirmLink(code.text);
                              ref.invalidate(myBackerProvider);
                            }),
                      child: Text(t.confirm),
                    )
                  : GoldButton(
                      key: E2eKeys.kickstarterBackerSend,
                      isBusy: isBusy.value,
                      onPressed: isBusy.value
                          ? null
                          : () => run(() async {
                              if (emailError(email.text) != null) {
                                failure.value =
                                    context.t.kickstarter.creators.errors.email;

                                return;
                              }

                              await backer.requestLink(email.text);
                              isCodeSent.value = true;
                            }),
                      child: Text(t.sendCode),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Linked extends HookConsumerWidget {
  const _Linked({required this.backer});

  final MyBacker backer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.backers.card;
    final isShown = useState(backer.showPublicly);
    final name = useTextEditingController(text: backer.publicName ?? '');
    final badge = backer.badge;

    Future<void> save() async {
      try {
        await ref
            .read(backerUseCaseProvider)
            .updateWall(
              showPublicly: isShown.value,
              publicName: name.text.trim().isEmpty ? null : name.text.trim(),
            );
        ref.invalidate(myBackerProvider);

        if (context.mounted) AppSnack.of(context).confirm(t.saved);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    return SurfaceCard(
      key: E2eKeys.kickstarterBackerCard,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            Row(
              spacing: 8,
              children: [
                Text(t.title, style: AppText.h3),
                if (badge != null && backer.isActive)
                  BackerBadge(
                    label: badge.label,
                    icon: badge.icon,
                    isLabelled: true,
                  ),
              ],
            ),
            Text(
              backer.isActive ? t.linked : t.inactive,
              style: AppText.bodyDim,
            ),
            ConsentCheckbox(
              key: E2eKeys.kickstarterBackerShowOnWall,
              label: t.showOnWall,
              isChecked: isShown.value,
              onChanged: (v) => isShown.value = v,
            ),
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: t.publicName),
            ),
            Align(
              alignment: .centerLeft,
              child: GhostButton(onPressed: save, child: Text(t.save)),
            ),
          ],
        ),
      ),
    );
  }
}
