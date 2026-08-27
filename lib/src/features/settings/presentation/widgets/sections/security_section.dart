import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/settings/application/sessions_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';

/// Settings → Security: verification, 2FA, password and active sessions.
///
/// 2FA has no backend at all — no TOTP, no MFA, nothing — so it is labelled
/// unbuilt rather than offered: a switch that flips and protects nothing reads
/// as a guarantee the account does not have.
///
/// The password row said the same thing and was wrong about it. The reset flow
/// exists end to end — `GET /user/password/reset`, `POST /user/password/change`,
/// and the two pages behind `/forgot-password` and `/reset-password/:token` —
/// and this row simply never linked to it. What does not exist is a signed-in
/// change (current password → new one), which is why the row sends people
/// through the e-mail route rather than opening a form here.
class SecuritySection extends StatelessWidget {
  const SecuritySection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.security;

    return SettingsCard(
      title: t.title,
      children: [
        const _VerificationRow(),
        SettingsRow(
          label: t.twoFa,
          description: t.twoFaDesc,
          control: const _Unbuilt(),
        ),
        SettingsRow(
          label: t.password,
          description: t.passwordDesc,
          control: GhostButton(
            onPressed: () => const ForgotPasswordRoute().push<void>(context),
            child: Text(t.changePassword),
          ),
        ),
        const _SessionsSection(),
      ],
    );
  }
}

/// Identity verification: where it stands, and the way in.
///
/// Unlike the two rows below it, this one has a backend — so it says what is
/// true of the account rather than "soon".
class _VerificationRow extends ConsumerWidget {
  const _VerificationRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;
    final status = ref.watch(kycStandingProvider).asData?.value.status;

    final (label, color) = switch (status) {
      KycStatus.approved => (t.settingsApproved, Palette.green),
      KycStatus.inReview => (t.settingsInReview, Palette.caution),
      KycStatus.rejected => (t.settingsRejected, Palette.red),
      _ => (t.settingsNotStarted, Palette.inkDim),
    };

    return SettingsRow(
      label: t.settingsRow,
      description: label,
      control: GestureDetector(
        onTap: () => const VerificationRoute().go(context),
        child: Text(
          t.settingsOpen,
          style: AppText.captionStrong.copyWith(color: color),
        ),
      ),
    );
  }
}

/// Stands in for a control that has nothing behind it yet.
class _Unbuilt extends StatelessWidget {
  const _Unbuilt();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.t.settings.security.soon,
      style: AppText.caption.copyWith(color: Palette.inkFaint),
    );
  }
}

/// The live "Active sessions" block: a header over the user's sessions, with the
/// current device flagged and every other device revocable.
class _SessionsSection extends ConsumerWidget {
  const _SessionsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.security;
    final sessions = ref.watch(activeSessionsProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(t.sessions, style: AppText.bodyStrong),
          const SizedBox(height: 12),
          sessions.when(
            data: (list) => _SessionList(sessions: list),
            loading: () => const _SessionsLoading(),
            error: (_, _) => const _SessionsError(),
          ),
        ],
      ),
    );
  }
}

class _SessionList extends StatelessWidget {
  const _SessionList({required this.sessions});

  final List<ActiveSession> sessions;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) return const _SessionsEmpty();

    return Column(
      mainAxisSize: .min,
      children: [
        for (final (i, session) in sessions.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          _SessionTile(session: session),
        ],
      ],
    );
  }
}

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.session});

  final ActiveSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.security;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: .center,
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: AppRadii.brSm,
            ),
            child: Icon(_iconFor(session), size: 18, color: Palette.inkDim),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(_deviceLabel(context, session), style: AppText.bodyStrong),
                const SizedBox(height: 2),
                Text(
                  _lastActive(context, session.lastActiveAt),
                  style: AppText.caption.copyWith(color: Palette.inkDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (session.isCurrent)
            Text(
              t.thisDevice,
              style: AppText.captionStrong.copyWith(color: Palette.green),
            )
          else
            _RevokeButton(
              onConfirm: () =>
                  ref.read(sessionActionsProvider.notifier).revoke(session.id),
            ),
        ],
      ),
    );
  }
}

class _RevokeButton extends StatelessWidget {
  const _RevokeButton({required this.onConfirm});

  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.security;

    return GestureDetector(
      onTap: () async {
        final isConfirmed = await showDialog<bool>(
          context: context,
          builder: (_) => const _RevokeSessionDialog(),
        );

        if (isConfirmed ?? false) onConfirm();
      },
      child: Text(
        t.revoke,
        style: AppText.captionStrong.copyWith(color: Palette.red),
      ),
    );
  }
}

/// The revoke confirmation, styled like the app's other modals (Add funds, Close
/// account): a rounded navy card with a ghost Cancel and a red-fill Revoke.
class _RevokeSessionDialog extends StatelessWidget {
  const _RevokeSessionDialog();

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings.security;

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Text(t.revokeTitle, style: AppText.h2),
              const SizedBox(height: 8),
              Text(t.revokeBody, style: AppText.bodyDim.copyWith(fontSize: 13)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: .end,
                children: [
                  GhostButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(t.cancel, style: AppText.bodyStrong),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: const BoxDecoration(
                        color: Palette.redFill16,
                        borderRadius: AppRadii.brMd,
                      ),
                      child: Text(
                        t.revoke,
                        style: AppText.bodyStrong.copyWith(color: Palette.red),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionsLoading extends StatelessWidget {
  const _SessionsLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: Palette.yellow,
        ),
      ),
    );
  }
}

class _SessionsError extends StatelessWidget {
  const _SessionsError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        context.t.settings.loadFailed,
        style: AppText.caption.copyWith(color: Palette.inkDim),
      ),
    );
  }
}

class _SessionsEmpty extends StatelessWidget {
  const _SessionsEmpty();

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(
      context.t.settings.security.sessionsEmpty,
      padding: const EdgeInsets.symmetric(vertical: 12),
    );
  }
}

IconData _iconFor(ActiveSession session) {
  final label = '${session.deviceName ?? ''} ${session.userAgent ?? ''}'
      .toLowerCase();
  const phoneHints = ['iphone', 'ipad', 'android', 'phone', 'mobile', 'pixel'];
  final isPhone = phoneHints.any(label.contains);

  return isPhone ? Icons.phone_iphone_rounded : Icons.laptop_mac_rounded;
}

String _deviceLabel(BuildContext context, ActiveSession session) {
  final name = session.deviceName;

  if (name != null && name.isNotEmpty) return name;

  final ua = session.userAgent;

  if (ua != null && ua.isNotEmpty) return _fromUserAgent(ua);

  return context.t.settings.security.unknownDevice;
}

/// A coarse "Browser · OS" label derived from a raw User-Agent, for sessions
/// created in a browser (which carry no client device name).
String _fromUserAgent(String ua) {
  final browser = switch (ua) {
    _ when ua.contains('Edg') => 'Edge',
    _ when ua.contains('OPR') || ua.contains('Opera') => 'Opera',
    _ when ua.contains('Chrome') => 'Chrome',
    _ when ua.contains('Firefox') => 'Firefox',
    _ when ua.contains('Safari') => 'Safari',
    _ => 'Browser',
  };

  final os = switch (ua) {
    _ when ua.contains('Windows') => 'Windows',
    _ when ua.contains('Mac OS') || ua.contains('Macintosh') => 'macOS',
    _ when ua.contains('Android') => 'Android',
    _ when ua.contains('iPhone') => 'iPhone',
    _ when ua.contains('iPad') => 'iPad',
    _ when ua.contains('Linux') => 'Linux',
    _ => null,
  };

  return os == null ? browser : '$browser · $os';
}

String _lastActive(BuildContext context, DateTime time) {
  final t = context.t.settings.security;

  final elapsed = DateTime.now().difference(time);

  if (elapsed.inMinutes < 1) return t.justNow;

  if (elapsed.inHours < 1) return t.minutesAgo(minutes: elapsed.inMinutes);

  if (elapsed.inDays < 1) return t.hoursAgo(hours: elapsed.inHours);

  return t.daysAgo(days: elapsed.inDays);
}
