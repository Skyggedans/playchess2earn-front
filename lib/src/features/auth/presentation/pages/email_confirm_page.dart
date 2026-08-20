import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_links.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_resend_row.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_state_icon.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart';

/// The e-mail verification landing (mockup `#verify` success and
/// `#verify-expired`). The confirmation e-mail links here at
/// `/emailconfirm/:token`; on mount it calls the backend confirm endpoint and
/// swaps between a brief verifying spinner, a verified success state, and the
/// expired/invalid dead-end.
class EmailConfirmPage extends HookConsumerWidget {
  const EmailConfirmPage({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.auth.verifyEmail;
    final status = useState(_ConfirmStatus.verifying);
    // Bumped by the retry button. The effect keys off it, so a retry re-runs the
    // request rather than merely re-rendering the spinner.
    final attempt = useState(0);

    useEffect(() {
      Future<void> confirm() async {
        final result = await ref
            .read(authControllerProvider.notifier)
            .confirmEmail(token);

        if (!context.mounted) return;

        // A dropped connection is not a dead link. Telling someone their link
        // expired when the request never left the device sends them to request
        // another one that will fail the same way.
        status.value = switch (result.error) {
          null => .verified,
          NetworkException() || ServerException() => .failed,
          _ => .expired,
        };
      }

      confirm();

      return null;
    }, [attempt.value]);

    return AuthScaffold(
      child: switch (status.value) {
        .verifying => _VerifyingState(title: t.verifyingTitle),
        .verified => _ResultState(
          icon: Icons.mark_email_read_outlined,
          title: t.successTitle,
          body: t.successBody,
          buttonLabel: t.signIn,
          onPressed: () => context.go('/signin'),
        ),
        // A dead link carries no e-mail we could resend to, so the expired state
        // collects one and re-issues the confirmation link itself.
        .expired => const _ExpiredState(),
        // Reachable again: the link may well be fine, so offer a retry rather
        // than sending the player off to mint a replacement.
        .failed => _ResultState(
          icon: Icons.cloud_off_outlined,
          title: t.failedTitle,
          body: t.failedBody,
          buttonLabel: t.retry,
          onPressed: () {
            status.value = .verifying;
            attempt.value++;
          },
        ),
      },
    );
  }
}

enum _ConfirmStatus { verifying, verified, expired, failed }

class _VerifyingState extends StatelessWidget {
  const _VerifyingState({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        const Align(
          alignment: .centerLeft,
          child: SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
        const SizedBox(height: 22),
        Text(title, style: AppText.display.copyWith(fontSize: 31)),
      ],
    );
  }
}

class _ResultState extends StatelessWidget {
  const _ResultState({
    required this.icon,
    required this.title,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String body;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Align(
          alignment: .centerLeft,
          child: AuthStateIcon(icon: icon),
        ),
        Text(title, style: AppText.display.copyWith(fontSize: 31)),
        const SizedBox(height: 9),
        Text(
          body,
          style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
        ),
        const SizedBox(height: 24),
        GoldButton(
          expand: true,
          onPressed: onPressed,
          child: Text(buttonLabel),
        ),
      ],
    );
  }
}

/// The expired/invalid-token dead-end (mockup `#verify-expired`). Since a dead
/// link carries no e-mail, it collects one and re-issues the confirmation link,
/// then swaps to a "check your inbox" state with a resend cooldown.
class _ExpiredState extends HookConsumerWidget {
  const _ExpiredState();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.auth.verifyEmail;
    final emailController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isSent = useState(false);
    final isBusy = useState(false);

    Future<void> resend() {
      return ref
          .read(authControllerProvider.notifier)
          .resendConfirmation(emailController.text.trim());
    }

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) {
        ShakeNotification().dispatch(context);

        return;
      }

      isBusy.value = true;

      await resend();

      if (!context.mounted) return;

      isBusy.value = false;
      isSent.value = true;
    }

    if (isSent.value) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          const Align(
            alignment: .centerLeft,
            child: AuthStateIcon(icon: Icons.mail_outline),
          ),
          Text(t.sentTitle, style: AppText.display.copyWith(fontSize: 31)),
          const SizedBox(height: 9),
          Text(
            t.sentBody(email: emailController.text.trim()),
            style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
          ),
          const SizedBox(height: 24),
          AuthResendRow(
            onResend: resend,
            label: t.resend,
            hint: t.resendHint,
            countdownLabel: (time) => t.resendIn(time: time),
          ),
          Center(
            child: AuthTextLink(
              label: t.backToSignIn,
              leadingIcon: Icons.arrow_back,
              onTap: () => context.go('/signin'),
            ),
          ),
        ],
      );
    }

    return ShakeableDialog(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            const Align(
              alignment: .centerLeft,
              child: AuthStateIcon(icon: Icons.schedule),
            ),
            Text(t.expiredTitle, style: AppText.display.copyWith(fontSize: 31)),
            const SizedBox(height: 9),
            Text(
              t.expiredBody,
              style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
            ),
            const SizedBox(height: 24),
            AuthTextField(
              label: t.email,
              controller: emailController,
              hint: 'you@example.com',
              keyboardType: .emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: .go,
              onFieldSubmitted: (_) => submit(),
              validator: (text) {
                final value = text?.trim() ?? '';

                if (value.isEmpty || !value.contains('@')) {
                  return t.invalidEmail;
                }

                return null;
              },
            ),
            const SizedBox(height: 18),
            GoldButton(
              expand: true,
              onPressed: isBusy.value ? null : submit,
              child: isBusy.value
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Palette.onPrimary,
                      ),
                    )
                  : Text(t.sendNewLink),
            ),
            const SizedBox(height: 22),
            Center(
              child: AuthTextLink(
                label: t.backToSignIn,
                leadingIcon: Icons.arrow_back,
                onTap: () => context.go('/signin'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
