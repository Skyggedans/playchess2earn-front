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
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_links.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_methods.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart';

enum _SignInAction { password, google }

/// The full-bleed sign-in page (mockup `#signin`). Navigated to as a top-level
/// route outside the app shell; on success it returns to [from] (the location a
/// signed-out user was bounced from) or home.
class SignInPage extends HookConsumerWidget {
  const SignInPage({super.key, this.from});

  final String? from;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.auth;
    final userNameController = useTextEditingController();
    final passwordController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final pendingAction = useState<_SignInAction?>(null);
    final errorMessage = useState<String?>(null);
    final isBusy = useState(false);

    void handleResult(AsyncValue<void> result) {
      if (result.hasError) {
        // The user aborted the OAuth flow — not an error to report.
        if (result.error is SignInCancelledException) return;

        errorMessage.value = _errorMessage(context, result.error);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) ShakeNotification().dispatch(context);
        });

        return;
      }

      context.go(from ?? '/');
    }

    Future<void> submitPassword() async {
      final userName = userNameController.text.trim();
      final password = passwordController.text.trim();

      if (!formKey.currentState!.validate()) {
        ShakeNotification().dispatch(context);

        return;
      }

      pendingAction.value = .password;
      errorMessage.value = null;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInWithPassword(userName, password);

      if (!context.mounted) return;

      isBusy.value = false;
      handleResult(result);
    }

    Future<void> signInGoogle() async {
      if (isBusy.value) return;

      pendingAction.value = .google;
      errorMessage.value = null;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInGoogle();

      if (!context.mounted) return;

      isBusy.value = false;
      handleResult(result);
    }

    void showStub() {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t.methods.notAvailable)));
    }

    return AuthScaffold(
      child: ShakeableDialog(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(
                t.signIn.title,
                style: AppText.display.copyWith(fontSize: 31),
              ),
              const SizedBox(height: 9),
              Text(
                t.signIn.subtitle,
                style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
              ),
              const SizedBox(height: 24),
              SocialRow(onGoogle: signInGoogle, onStub: showStub),
              WalletButton(label: t.signIn.walletLabel, onPressed: showStub),
              const OrDivider(),
              if (errorMessage.value != null)
                AuthBanner(message: errorMessage.value!),
              AuthTextField(
                label: t.signIn.email,
                controller: userNameController,
                hint: 'you@example.com',
                keyboardType: .emailAddress,
                autofillHints: const [AutofillHints.username],
                validator: (text) {
                  final value = text?.trim() ?? '';

                  if (value.isEmpty || !value.contains('@')) {
                    return t.signIn.invalidEmail;
                  }

                  return null;
                },
              ),
              const SizedBox(height: 14),
              AuthPasswordField(
                label: t.signIn.password,
                controller: passwordController,
                autofillHints: const [AutofillHints.password],
                textInputAction: .go,
                onFieldSubmitted: (_) => submitPassword(),
                trailingLink: AuthTextLink(
                  label: t.signIn.forgotPassword,
                  fontSize: 12.5,
                  onTap: () => context.go('/forgot-password'),
                ),
                validator: (text) {
                  if (text == null || text.trim().isEmpty) {
                    return t.signIn.passwordRequired;
                  }

                  return null;
                },
              ),
              const SizedBox(height: 18),
              GoldButton(
                expand: true,
                onPressed: isBusy.value ? null : submitPassword,
                child:
                    isBusy.value &&
                        pendingAction.value == _SignInAction.password
                    ? const _ButtonSpinner()
                    : Text(t.signIn.signIn),
              ),
              AuthFooter(
                text: t.signIn.noAccount,
                linkLabel: t.signIn.createAccount,
                onTap: () => context.go('/signup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _errorMessage(BuildContext context, Object? error) {
    final t = context.t.auth.signIn;

    return switch (error) {
      InvalidCredentialsException() => t.errorInvalidCredentials,
      NetworkException() => t.errorNetwork,
      ServerException() => t.errorServer,
      SignInCancelledException() => null,
      _ => t.errorUnknown,
    };
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: Palette.onPrimary,
      ),
    );
  }
}
