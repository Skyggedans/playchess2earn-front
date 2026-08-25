import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/onboarding/application/onboarding_providers.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/link_platform.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_step_header.dart';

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

    // A link is only allowed to override the self-assessment when it actually
    // yielded an importable rating (a speed cleared the games floor, so the
    // backend returned a seed). A verified-but-empty account leaves the cards
    // active so the player can still set a level.
    final isImportable = linkedAccount?.seedPreview != null;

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
      children: [
        OnbStepHeader(title: t.title, subtitle: t.subtitle),
        _LevelGrid(
          selected: pickedLevel,
          isDimmed: isImportable,
          onPick: onPick,
        ),
        const SizedBox(height: 18),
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

class _LevelGrid extends StatelessWidget {
  const _LevelGrid({
    required this.selected,
    required this.isDimmed,
    required this.onPick,
  });

  final StrengthLevel? selected;
  final bool isDimmed;
  final ValueChanged<StrengthLevel?> onPick;

  @override
  Widget build(BuildContext context) {
    final levels = StrengthLevel.values;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = !constraints.isNarrowerThan(Breakpoints.smallPhone);

        if (!isWide) {
          return Column(
            children: [
              for (final (i, level) in levels.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                  child: _LevelCard(
                    level: level,
                    isSelected: selected == level,
                    isDimmed: isDimmed,
                    onTap: isDimmed ? null : () => onPick(level),
                  ),
                ),
            ],
          );
        }

        final rowCount = (levels.length / 2).ceil();

        return Column(
          children: [
            for (final row in List.generate(rowCount, (r) => r))
              Padding(
                padding: EdgeInsets.only(top: row == 0 ? 0 : 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: .stretch,
                    children: [
                      Expanded(
                        child: _LevelCard(
                          level: levels[row * 2],
                          isSelected: selected == levels[row * 2],
                          isDimmed: isDimmed,
                          onTap: isDimmed
                              ? null
                              : () => onPick(levels[row * 2]),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: row * 2 + 1 < levels.length
                            ? _LevelCard(
                                level: levels[row * 2 + 1],
                                isSelected: selected == levels[row * 2 + 1],
                                isDimmed: isDimmed,
                                onTap: isDimmed
                                    ? null
                                    : () => onPick(levels[row * 2 + 1]),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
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
      opacity: isDimmed ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.brLg,
          hoverColor: Palette.navy3,
          child: Ink(
            decoration: BoxDecoration(
              color: isSelected ? Palette.navy3 : Palette.navy2,
              borderRadius: AppRadii.brLg,
              border: Border.all(
                color: isSelected ? Palette.yellow : Palette.line,
              ),
              boxShadow: isSelected ? primaryShadow : null,
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              copy.name,
                              style: AppText.bodyStrong.copyWith(
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          Text(
                            copy.band.toUpperCase(),
                            style: AppText.statusLabel.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                          if (isSelected) const SizedBox(width: 22),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        copy.desc,
                        style: AppText.caption.copyWith(
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Pill(child: Text(t.startAt(rating: level.startRating))),
                    ],
                  ),
                ),
                if (isSelected)
                  const Positioned(top: 12, right: 12, child: _CheckDot()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckDot extends StatelessWidget {
  const _CheckDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(color: Palette.yellow, shape: .circle),
      child: const Icon(Icons.check, size: 12, color: Palette.onPrimary),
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
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      t.importTitle,
                      style: AppText.captionStrong.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(t.importSub, style: AppText.captionFaint),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              _Seg(platform: platform, onPlatform: onPlatform),
            ],
          ),
          const SizedBox(height: 12),
          if (platform == .lichess)
            GhostButton(
              onPressed: isBusy ? null : onConnectLichess,
              expand: true,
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
          if (linkedAccount case final account?) ...[
            const SizedBox(height: 12),
            if (account.seedPreview != null)
              _ImportResult(account: account)
            else
              _ImportEmptyNotice(account: account),
          ],
        ],
      ),
    );
  }
}

class _Seg extends StatelessWidget {
  const _Seg({required this.platform, required this.onPlatform});

  final LinkPlatform platform;
  final ValueChanged<LinkPlatform> onPlatform;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.strength;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy0.withValues(alpha: 0.55),
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          _SegButton(
            label: t.lichess,
            isOn: platform == .lichess,
            onTap: () => onPlatform(.lichess),
          ),
          const SizedBox(width: 2),
          _SegButton(
            label: t.chesscom,
            isOn: platform == .chesscom,
            onTap: () => onPlatform(.chesscom),
          ),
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
      borderRadius: const BorderRadius.all(Radius.circular(6)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isOn ? Palette.navy4 : Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: isOn ? Palette.ink : Palette.inkDim,
          ),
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
            const SizedBox(width: 10),
            GhostButton(
              onPressed: isBusy ? null : onGetCode,
              child: Text(t.getCode),
            ),
          ],
        ),
        if (challenge case final challenge?) ...[
          const SizedBox(height: 12),
          Text(t.codeStep, style: AppText.caption),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Palette.navy0.withValues(alpha: 0.55),
              borderRadius: AppRadii.brSm,
              border: Border.all(color: Palette.lineStrong),
            ),
            child: SelectableText(
              challenge.token,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
          const SizedBox(height: 10),
          GhostButton(
            onPressed: isBusy ? null : onVerify,
            child: Text(isBusy ? t.verifying : t.verify),
          ),
        ],
      ],
    );
  }
}

/// The green "verified" result row (mockup `.imp-res`) — shows the fetched
/// external rating and the seed it maps to.
class _ImportResult extends StatelessWidget {
  const _ImportResult({required this.account});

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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.green.withValues(alpha: 0.07),
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        border: Border.all(color: Palette.green.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 16,
            color: Palette.green,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.verifiedChip(
                username: account.username,
                platform: account.platform.label,
                speed: speed,
                rating: external ?? 0,
                seed: account.seedPreview ?? 0,
              ),
              style: AppText.caption.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when an account is verified but has too few rated games to import a
/// rating (the seed converter's games floor left nothing to seed). Unlike
/// [_ImportResult] it isn't a "success" — it just confirms the link and points
/// the player back to the self-assessment, which stays active.
class _ImportEmptyNotice extends StatelessWidget {
  const _ImportEmptyNotice({required this.account});

  final LinkedAccount account;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.strength;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.yellowFill08,
        borderRadius: const BorderRadius.all(Radius.circular(11)),
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: Palette.yellow),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.emptyImport(
                username: account.username,
                platform: account.platform.label,
              ),
              style: AppText.caption.copyWith(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
