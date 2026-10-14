import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_exclude_dialog.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_reality_dialog.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_timeout_dialog.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_format.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_exclusion_card.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_excluded_panel.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_limits_card.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_reality_card.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_support_card.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_timeout_card.dart';
import 'package:playchess2earn/src/features/settings/integration/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Settings → Responsible play, whole.
///
/// A self-exclusion replaces the cards here and nowhere else: the money side is
/// closed, but withdrawals, casual chess and watching all stay open, so this is
/// a section takeover rather than a gate over the app.
class ResponsiblePlayView extends HookConsumerWidget {
  const ResponsiblePlayView({super.key});

  /// Long enough to read "Raise scheduled — active in 24 h" and no longer.
  static const _noticeDuration = Duration(milliseconds: 2600);

  static final _supportEmail = Uri(scheme: 'mailto', path: supportEmail);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.responsible;
    final stateAsync = ref.watch(responsibleProvider);
    final notice = useState<String?>(null);
    final noticeTimer = useRef<Timer?>(null);

    useEffect(
      () =>
          () => noticeTimer.value?.cancel(),
      const [],
    );

    void say(String message) {
      notice.value = message;
      noticeTimer.value?.cancel();
      noticeTimer.value = Timer(_noticeDuration, () => notice.value = null);
    }

    final notifier = ref.read(responsibleProvider.notifier);

    Future<void> selectLimit(
      ResponsibleLimitField field,
      double? capUsd,
    ) async {
      final outcome = await notifier.setLimit(field: field, capUsd: capUsd);

      say(switch (outcome) {
        .lowered => t.limits.loweredToast(
          value: capUsd == null ? t.limits.noLimit : rgAmount(capUsd),
        ),
        .raiseScheduled => t.limits.raiseToast,
        .unchanged => '',
        .failed => t.limits.failedToast,
      });
    }

    // Every one of these returns whether the server took it, and every one of
    // them used to throw that answer away — a timeout the backend refused
    // looked exactly like one it started.
    void sayIfFailed(bool isWritten) {
      if (!isWritten) say(t.limits.failedToast);
    }

    Future<void> startTimeout(int days) async {
      final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (_) => RgTimeoutDialog(days: days),
      );

      if (isConfirmed != true) return;

      sayIfFailed(await notifier.startTimeout(days));
    }

    Future<void> startExclusion(int? months) async {
      final result = await showDialog<RgExcludeResult>(
        context: context,
        builder: (_) => RgExcludeDialog(months: months),
      );

      switch (result) {
        case .confirmed:
          sayIfFailed(await notifier.startSelfExclusion(months));
        case .switchToTimeout:
          // Deliberately the longest timeout on offer: the point of the offer
          // is that it blocks the same things, and a shorter one would not.
          await startTimeout(30);
        case _:
          return;
      }
    }

    // The preview shows the same dialog and ignores its answer: nothing here
    // should start a break or sign anybody out.
    Future<void> previewReminder(ResponsibleState state) =>
        showDialog<RgRealityChoice>(
          context: context,
          builder: (_) => RgRealityDialog(
            elapsed: const Duration(hours: 2, minutes: 4),
            moneyGames: 14,
            netResultUsd: -12.5,
            intervalMinutes: state.realityCheckMinutes ?? 60,
          ),
        );

    return Stack(
      children: [
        stateAsync.when(
          skipLoadingOnReload: true,
          loading: () => const SettingsLoadingCard(),
          error: (_, _) => SettingsErrorCard(
            onRetry: () => ref.invalidate(responsibleProvider),
          ),
          data: (state) => _Body(
            state: state,
            onSelectLimit: selectLimit,
            onCancelRaise: (field) async {
              if (await notifier.cancelPendingRaise(field)) {
                say(t.limits.cancelledToast);
              } else {
                say(t.limits.failedToast);
              }
            },
            onSelectRealityCheck: (minutes) async =>
                sayIfFailed(await notifier.setRealityCheckMinutes(minutes)),
            onPreviewReminder: () => previewReminder(state),
            onPickTimeout: startTimeout,
            onPickExclusion: startExclusion,
            onRequestReopen: () async =>
                sayIfFailed(await notifier.requestReopen()),
            onWriteToSupport: () =>
                launchUrl(_supportEmail, mode: .externalApplication),
          ),
        ),
        if (notice.value case final message? when message.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Center(child: _Notice(message: message)),
          ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.state,
    required this.onSelectLimit,
    required this.onCancelRaise,
    required this.onSelectRealityCheck,
    required this.onPreviewReminder,
    required this.onPickTimeout,
    required this.onPickExclusion,
    required this.onRequestReopen,
    required this.onWriteToSupport,
  });

  final ResponsibleState state;
  final void Function(ResponsibleLimitField field, double? capUsd)
  onSelectLimit;
  final void Function(ResponsibleLimitField field) onCancelRaise;
  final void Function(int? minutes) onSelectRealityCheck;
  final VoidCallback onPreviewReminder;
  final void Function(int days) onPickTimeout;
  final void Function(int? months) onPickExclusion;
  final VoidCallback onRequestReopen;
  final VoidCallback onWriteToSupport;

  @override
  Widget build(BuildContext context) {
    final activeBreak = state.activeBreak;

    if (activeBreak != null && activeBreak.isSelfExclusion) {
      return RgExcludedPanel(
        activeBreak: activeBreak,
        onRequestReopen: onRequestReopen,
        onWriteToSupport: onWriteToSupport,
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 18,
      children: [
        // A running timeout adds a banner and changes nothing else: every card
        // stays editable, because the one thing you are still allowed to do is
        // make the pause longer.
        if (activeBreak != null) RgTimeoutBanner(activeBreak: activeBreak),
        RgLimitsCard(
          state: state,
          onSelect: onSelectLimit,
          onCancelRaise: onCancelRaise,
        ),
        RgRealityCard(
          state: state,
          onSelect: onSelectRealityCheck,
          onPreview: onPreviewReminder,
        ),
        RgTimeoutCard(state: state, onPick: onPickTimeout),
        RgExclusionCard(state: state, onPick: onPickExclusion),
        RgSupportCard(onWriteToSupport: onWriteToSupport),
      ],
    );
  }
}

/// What the mockup's toast says after a limit moves.
class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Text(message, style: AppText.captionStrong),
    );
  }
}
