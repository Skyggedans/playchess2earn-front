import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_banner.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_links.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_methods.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart';

enum _SignInAction { password, google, wallet }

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
    // Set only for an unconfirmed address, where the way forward is a fresh
    // link rather than a retyped password.
    final canResendConfirmation = useState(false);
    final isResendSent = useState(false);
    // A rejected e-mail/password pair outlines both boxes — the server does not
    // say which of the two was wrong — until either is edited.
    final hasRejectedCredentials = useState(false);
    final isBusy = useState(false);
    final hasWallet = ref.watch(isWalletAvailableProvider);

    void clearRejectedCredentials(String _) =>
        hasRejectedCredentials.value = false;

    Future<void> resendConfirmation() async {
      isResendSent.value = true;

      // Fire and forget: the server answers 204 for an unknown or already
      // confirmed address too, so there is no outcome worth reporting — and
      // reporting one would leak whether the address exists.
      await ref
          .read(authControllerProvider.notifier)
          .resendConfirmation(userNameController.text.trim());
    }

    void handleResult(AsyncValue<void> result) {
      if (result.hasError) {
        // The user closed the OAuth window, or declined in their wallet —
        // decisions, not errors, and nothing to report about either.
        if (result.error is SignInCancelledException ||
            result.error is WalletSignatureRejectedException) {
          return;
        }

        errorMessage.value = _errorMessage(context, result.error);
        canResendConfirmation.value =
            result.error is EmailNotConfirmedException;
        hasRejectedCredentials.value =
            result.error is InvalidCredentialsException;
        isResendSent.value = false;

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
      canResendConfirmation.value = false;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInWithPassword(userName, password);

      if (!context.mounted) return;

      isBusy.value = false;
      handleResult(result);
    }

    Future<void> signInWallet() async {
      if (isBusy.value) return;

      pendingAction.value = .wallet;
      errorMessage.value = null;
      canResendConfirmation.value = false;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInWallet();

      if (!context.mounted) return;

      isBusy.value = false;
      handleResult(result);
    }

    Future<void> signInGoogle() async {
      if (isBusy.value) return;

      pendingAction.value = .google;
      errorMessage.value = null;
      canResendConfirmation.value = false;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInGoogle();

      if (!context.mounted) return;

      isBusy.value = false;
      handleResult(result);
    }

    return AuthScaffold(
      child: ShakeableDialog(
        // One autofill group, so the browser sees a login and its password
        // as one form: without it each field is a form of its own on the web,
        // and Safari asked for a username to save the password under (EG-793).
        child: AutofillGroup(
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
                SocialRow(onGoogle: signInGoogle),
                WalletButton(
                  label: t.signIn.walletLabel,
                  subtitle: hasWallet ? null : t.methods.walletNoProvider,
                  isBusy: isBusy.value && pendingAction.value == .wallet,
                  onPressed: hasWallet && !isBusy.value ? signInWallet : null,
                ),
                const OrDivider(),
                if (errorMessage.value != null)
                  AuthBanner(
                    message: isResendSent.value
                        ? t.signIn.resendSent
                        : errorMessage.value!,
                    actionLabel:
                        canResendConfirmation.value && !isResendSent.value
                        ? t.signIn.errorEmailNotConfirmedAction
                        : null,
                    onAction: canResendConfirmation.value && !isResendSent.value
                        ? resendConfirmation
                        : null,
                  ),
                AuthTextField(
                  key: E2eKeys.signInEmail,
                  label: t.signIn.email,
                  controller: userNameController,
                  hint: 'you@example.com',
                  keyboardType: .emailAddress,
                  autofillHints: const [AutofillHints.username],
                  hasError: hasRejectedCredentials.value,
                  onChanged: clearRejectedCredentials,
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
                  key: E2eKeys.signInPassword,
                  label: t.signIn.password,
                  controller: passwordController,
                  autofillHints: const [AutofillHints.password],
                  hasError: hasRejectedCredentials.value,
                  onChanged: clearRejectedCredentials,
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
                  key: E2eKeys.signInSubmit,
                  expand: true,
                  onPressed: isBusy.value ? null : submitPassword,
                  isBusy:
                      isBusy.value &&
                      pendingAction.value == _SignInAction.password,
                  child: Text(t.signIn.signIn),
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
      ),
    );
  }

  String? _errorMessage(BuildContext context, Object? error) {
    final t = context.t.auth.signIn;

    return switch (error) {
      EmailNotConfirmedException() => t.errorEmailNotConfirmed,
      ProviderEmailNotVerifiedException() => t.errorProviderEmailNotVerified,
      AccountDisabledException() => t.errorAccountDisabled,
      WalletUnavailableException() => t.errorWalletUnavailable,
      WalletRequestPendingException() => t.errorWalletPending,
      WalletNoAccountException() => t.errorWalletNoAccount,
      WalletProviderException() => t.errorWalletProvider,
      WalletSignatureRejectedException() => null,
      InvalidCredentialsException() => t.errorInvalidCredentials,
      TooManyAttemptsException() => t.errorTooManyAttempts,
      NetworkException() => t.errorNetwork,
      ServerException() => t.errorServer,
      SignInCancelledException() => null,
      _ => t.errorUnknown,
    };
  }
}
