import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/onboarding/application/onboarding_providers.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/link_platform.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';

/// Step 1 — self-assessment level cards plus a verified lichess/chess.com import.
/// A verified import dims the cards and shows the seed-preview chip; it overrides
/// the self-assessment when onboarding is finished (mockup `StepStrength`, but
/// with real ownership verification instead of a naive "fetch").
class StepStrength extends HookConsumerWidget {
  const StepStrength({
    super.key,
    required this.pickedLevel,
    required this.onPick,
    required this.linkedAccount,
    required this.onLinked,
  });

  final StrengthLevel? pickedLevel;
  final ValueChanged<StrengthLevel?> onPick;
  final LinkedAccount? linkedAccount;
  final ValueChanged<LinkedAccount> onLinked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.onboarding.strength;
    final platform = useState(LinkPlatform.lichess);
    final usernameController = useTextEditingController();
    final challenge = useState<ChessComChallenge?>(null);
    final isBusy = useState(false);

    final isImported = linkedAccount != null;

    Future<void> connectLichess() async {
      if (isBusy.value) return;

      isBusy.value = true;

      final result = await ref
          .read(onboardingControllerProvider.notifier)
          .linkLichess();

      isBusy.value = false;

      if (!context.mounted) return;

      result.when(
        data: onLinked,
        error: (_, _) => _snack(context, t.linkFailed),
        loading: () {},
      );
    }

    Future<void> getChessComCode() async {
      final username = usernameController.text.trim();

      if (username.isEmpty || isBusy.value) return;

      isBusy.value = true;

      final result = await ref
          .read(onboardingControllerProvider.notifier)
          .startChessCom(username);

      isBusy.value = false;

      if (!context.mounted) return;

      result.when(
        data: (value) => challenge.value = value,
        error: (_, _) => _snack(context, t.linkFailed),
        loading: () {},
      );
    }

    Future<void> verifyChessCom() async {
      if (isBusy.value) return;

      isBusy.value = true;

      final result = await ref
          .read(onboardingControllerProvider.notifier)
          .verifyChessCom();

      isBusy.value = false;

      if (!context.mounted) return;

      result.when(
        data: (value) {
          final account = value.account;

          if (value.verified && account != null) {
            onLinked(account);
          } else {
            _snack(context, t.notYet);
          }
        },
        error: (_, _) => _snack(context, t.linkFailed),
        loading: () {},
      );
    }

    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.bodyDim),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: StrengthLevel.values
              .map(
                (level) => _LevelCard(
                  level: level,
                  isSelected: pickedLevel == level,
                  isDimmed: isImported,
                  onTap: isImported ? null : () => onPick(level),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),
        _ImportPanel(
          platform: platform.value,
          onPlatform: (value) => platform.value = value,
          usernameController: usernameController,
          challenge: challenge.value,
          isBusy: isBusy.value,
          linkedAccount: linkedAccount,
          onConnectLichess: connectLichess,
          onGetCode: getChessComCode,
          onVerify: verifyChessCom,
        ),
      ],
    );
  }
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.isSelected,
    required this.isDimmed,
    required this.onTap,
  });

  final StrengthLevel level;
  final bool isSelected;
  final bool isDimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.strength;

    final copy = switch (level) {
      .newcomer => (
        name: t.levels.newcomer.name,
        band: t.levels.newcomer.band,
        desc: t.levels.newcomer.desc,
      ),
      .casual => (
        name: t.levels.casual.name,
        band: t.levels.casual.band,
        desc: t.levels.casual.desc,
      ),
      .club => (
        name: t.levels.club.name,
        band: t.levels.club.band,
        desc: t.levels.club.desc,
      ),
      .titled => (
        name: t.levels.titled.name,
        band: t.levels.titled.band,
        desc: t.levels.titled.desc,
      ),
    };

    return Opacity(
      opacity: isDimmed ? 0.45 : 1,
      child: SizedBox(
        width: 260,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.brMd,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isSelected ? Palette.yellowFill08 : Palette.navy2,
              borderRadius: AppRadii.brMd,
              border: Border.all(
                color: isSelected ? Palette.yellow : Palette.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(copy.name, style: AppText.bodyStrong)),
                    Text(copy.band, style: AppText.statusLabel),
                  ],
                ),
                const SizedBox(height: 6),
                Text(copy.desc, style: AppText.caption),
                const SizedBox(height: 8),
                Text(t.startAt(rating: level.startRating), style: AppText.pill),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImportPanel extends StatelessWidget {
  const _ImportPanel({
    required this.platform,
    required this.onPlatform,
    required this.usernameController,
    required this.challenge,
    required this.isBusy,
    required this.linkedAccount,
    required this.onConnectLichess,
    required this.onGetCode,
    required this.onVerify,
  });

  final LinkPlatform platform;
  final ValueChanged<LinkPlatform> onPlatform;
  final TextEditingController usernameController;
  final ChessComChallenge? challenge;
  final bool isBusy;
  final LinkedAccount? linkedAccount;
  final VoidCallback onConnectLichess;
  final VoidCallback onGetCode;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.strength;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(t.importTitle, style: AppText.bodyStrong),
          const SizedBox(height: 4),
          Text(t.importSub, style: AppText.caption),
          const SizedBox(height: 12),
          Row(
            children: [
              _SegButton(
                label: t.lichess,
                isOn: platform == .lichess,
                onTap: () => onPlatform(.lichess),
              ),
              const SizedBox(width: 8),
              _SegButton(
                label: t.chesscom,
                isOn: platform == .chesscom,
                onTap: () => onPlatform(.chesscom),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (platform == .lichess)
            FilledButton(
              onPressed: isBusy ? null : onConnectLichess,
              child: Text(isBusy ? t.connecting : t.connectLichess),
            )
          else
            _ChessComFlow(
              usernameController: usernameController,
              challenge: challenge,
              isBusy: isBusy,
              onGetCode: onGetCode,
              onVerify: onVerify,
            ),
          if (linkedAccount != null) ...[
            const SizedBox(height: 14),
            _VerifiedChip(account: linkedAccount!),
          ],
        ],
      ),
    );
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton({
    required this.label,
    required this.isOn,
    required this.onTap,
  });

  final String label;
  final bool isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.brSm,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isOn ? Palette.yellowFill12 : Palette.navy2,
          borderRadius: AppRadii.brSm,
          border: Border.all(color: isOn ? Palette.yellow : Palette.line),
        ),
        child: Text(
          label,
          style: isOn ? AppText.captionStrong : AppText.captionMedium,
        ),
      ),
    );
  }
}

class _ChessComFlow extends StatelessWidget {
  const _ChessComFlow({
    required this.usernameController,
    required this.challenge,
    required this.isBusy,
    required this.onGetCode,
    required this.onVerify,
  });

  final TextEditingController usernameController;
  final ChessComChallenge? challenge;
  final bool isBusy;
  final VoidCallback onGetCode;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.strength;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: usernameController,
                decoration: InputDecoration(hintText: t.usernameHint),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: isBusy ? null : onGetCode,
              child: Text(t.getCode),
            ),
          ],
        ),
        if (challenge != null) ...[
          const SizedBox(height: 12),
          Text(t.codeStep, style: AppText.caption),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Palette.navy2,
              borderRadius: AppRadii.brSm,
              border: Border.all(color: Palette.lineStrong),
            ),
            child: SelectableText(
              challenge!.token,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: isBusy ? null : onVerify,
            child: Text(isBusy ? t.verifying : t.verify),
          ),
        ],
      ],
    );
  }
}

class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.account});

  final LinkedAccount account;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.strength;

    final speed = account.seedSpeed?.toLowerCase() ?? '';

    final external = switch (account.seedSpeed) {
      'BULLET' => account.bullet,
      'BLITZ' => account.blitz,
      'RAPID' => account.rapid,
      'CLASSICAL' => account.classical,
      _ => null,
    };

    return Row(
      crossAxisAlignment: .start,
      children: [
        const Icon(Icons.check_circle_outline, size: 18, color: Palette.green),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t.verifiedChip(
              username: account.username,
              platform: account.platform.label,
              speed: speed,
              rating: external ?? 0,
              seed: account.seedPreview ?? 0,
            ),
            style: AppText.caption,
          ),
        ),
      ],
    );
  }
}
