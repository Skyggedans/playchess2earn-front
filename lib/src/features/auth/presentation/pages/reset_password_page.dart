import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_banner.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/password_strength.dart';

/// The set-a-new-password page (mockup `#reset`), reached from the reset-link
/// e-mail at `/reset-password/:token`. The CTA unlocks once the password is
/// strong and both fields match; an invalid/expired token surfaces a banner.
class ResetPasswordPage extends HookConsumerWidget {
  const ResetPasswordPage({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.auth.resetPassword;
    final passwordController = useTextEditingController();
    final confirmController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final errorMessage = useState<String?>(null);
    // A dead link has one way on — a fresh one — so its banner offers it.
    final isDeadLink = useState(false);
    final isBusy = useState(false);

    // Rebuild as either field changes so the CTA gate re-evaluates.
    useListenable(passwordController);
    useListenable(confirmController);

    final password = passwordController.text;
    final canSubmit =
        isPasswordStrong(password) &&
        password == confirmController.text &&
        !isBusy.value;

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) {
        ShakeNotification().dispatch(context);

        return;
      }

      errorMessage.value = null;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .changePassword(token, password);

      if (!context.mounted) return;

      isBusy.value = false;

      if (result.hasError) {
        errorMessage.value = _errorMessage(context, result.error);
        isDeadLink.value = switch (result.error) {
          ExpiredTokenException() || InvalidTokenException() => true,
          _ => false,
        };

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) ShakeNotification().dispatch(context);
        });

        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t.successBody)));

      context.go('/signin');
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
              ?switch (errorMessage.value) {
                final message? => AuthBanner(
                  message: message,
                  actionLabel: isDeadLink.value ? t.requestNewLink : null,
                  onAction: () => context.go('/forgot-password'),
                ),
                null => null,
              },
              AuthPasswordField(
                label: t.newPassword,
                controller: passwordController,
                hint: '8+ characters',
                showMeter: true,
                autofillHints: const [AutofillHints.newPassword],
                validator: (text) {
                  if (text == null || !isPasswordStrong(text)) {
                    return t.weakPassword;
                  }

                  return null;
                },
              ),
              const SizedBox(height: 14),
              AuthPasswordField(
                label: t.confirmPassword,
                controller: confirmController,
                hint: t.confirmHint,
                textInputAction: .go,
                // Checked as it is typed once touched: the CTA stays disabled
                // until the two match, so a submit-only check could never say
                // why (mockup `ResetPw`).
                autovalidateMode: .onUserInteraction,
                onFieldSubmitted: (_) {
                  if (canSubmit) submit();
                },
                validator: (text) {
                  // An emptied field is not yet a mismatch, as in the mockup.
                  if (text == null || text.isEmpty) return null;

                  if (text != passwordController.text) {
                    return t.mismatch;
                  }

                  return null;
                },
              ),
              const SizedBox(height: 18),
              GoldButton(
                expand: true,
                onPressed: canSubmit ? submit : null,
                isBusy: isBusy.value,
                child: Text(t.submit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every failure used to collapse to "this link has expired", which is wrong
/// advice for a dropped connection and for a server fault — neither is fixed by
/// requesting a new link.
String? _errorMessage(BuildContext context, Object? error) {
  final t = context.t.auth.resetPassword;

  return switch (error) {
    ExpiredTokenException() || InvalidTokenException() => t.invalidToken,
    WeakPasswordException() => t.weakPassword,
    TooManyAttemptsException() => t.errorTooManyAttempts,
    NetworkException() => t.errorNetwork,
    ServerException() => t.errorServer,
    _ => t.errorUnknown,
  };
}
