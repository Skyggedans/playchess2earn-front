import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_links.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_resend_row.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_state_icon.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart';

/// The forgot-password page (mockup `#forgot` → `#forgot-sent`). Step 1 requests
/// a reset link; step 2 confirms it was sent. The backend 404s on an unknown
/// e-mail (user enumeration), so we always show the sent state regardless of the
/// result — it never reveals whether the address is registered.
class ForgotPasswordPage extends HookConsumerWidget {
  const ForgotPasswordPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.auth.forgotPassword;
    final emailController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isSent = useState(false);
    final isBusy = useState(false);

    Future<void> request() async {
      isBusy.value = true;

      await ref
          .read(authControllerProvider.notifier)
          .requestPasswordReset(emailController.text.trim());

      if (!context.mounted) return;

      isBusy.value = false;
      isSent.value = true;
    }

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) {
        ShakeNotification().dispatch(context);

        return;
      }

      await request();
    }

    if (isSent.value) {
      return AuthScaffold(
        child: Column(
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
              onResend: request,
              label: t.resend,
              hint: t.resendHint,
              countdownLabel: (time) => t.resendIn(time: time),
            ),
            AuthFooter(
              text: t.wrongAddress,
              linkLabel: t.editIt,
              onTap: () => isSent.value = false,
            ),
          ],
        ),
      );
    }

    return AuthScaffold(
      child: ShakeableDialog(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(t.title, style: AppText.display.copyWith(fontSize: 31)),
              const SizedBox(height: 9),
              Text(
                t.subtitle,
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
                    : Text(t.send),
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
      ),
    );
  }
}
