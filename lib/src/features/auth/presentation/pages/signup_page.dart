import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_banner.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_links.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_methods.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_resend_row.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_state_icon.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/password_strength.dart';

enum _SignUpAction { password, google, wallet }

/// The full-bleed sign-up page (mockup `#signup`). Collects e-mail, username and
/// password (with a live strength meter) behind two consent gates, then swaps to
/// a "check your inbox" confirmation on success.
class SignUpPage extends HookConsumerWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.auth;
    final userNameController = useTextEditingController();
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final hasAgreedTerms = useState(false);
    final hasConfirmedAdult = useState(false);
    final isSignUpComplete = useState(false);
    final pendingAction = useState<_SignUpAction?>(null);
    final errorMessage = useState<String?>(null);
    // A duplicate address is the one sign-up failure with an obvious next step,
    // so it gets a link straight to sign-in (mockup `#signup/taken`).
    final isEmailTaken = useState(false);
    // A taken nickname keeps its banner, and outlines the field it is about.
    // Both flags clear the moment their field is edited.
    final isNicknameTaken = useState(false);
    final isBusy = useState(false);
    final hasWallet = ref.watch(isWalletAvailableProvider);

    // The consent line names two documents, and both names are links. Pushed
    // rather than gone to, so the half-filled form is still here when the
    // reader comes back.
    final termsLink = useMemoized(TapGestureRecognizer.new);
    final privacyLink = useMemoized(TapGestureRecognizer.new);

    useEffect(() {
      return () {
        termsLink.dispose();
        privacyLink.dispose();
      };
    }, const []);

    termsLink.onTap = () => unawaited(context.push<void>('/terms'));
    privacyLink.onTap = () => unawaited(context.push<void>('/privacy'));

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) {
        ShakeNotification().dispatch(context);

        return;
      }

      pendingAction.value = .password;
      errorMessage.value = null;
      isEmailTaken.value = false;
      isNicknameTaken.value = false;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signUp(
            userNameController.text.trim(),
            emailController.text.trim(),
            passwordController.text.trim(),
          );

      if (!context.mounted) return;

      isBusy.value = false;

      if (result.hasError) {
        errorMessage.value = _errorMessage(context, result.error);
        isEmailTaken.value = result.error is EmailAlreadyInUseException;
        isNicknameTaken.value = result.error is NicknameAlreadyInUseException;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) ShakeNotification().dispatch(context);
        });

        return;
      }

      ref.read(analyticsProvider).log(AnalyticsEvent.signUp(method: 'email'));

      // The account exists; now try the door. A server that asks for the
      // e-mail link refuses with EMAIL_NOT_CONFIRMED, and the player is told to
      // check their mail as before. One that does not (a stand under manual
      // test, EG-726) lets them in, and typing the same two fields again on the
      // sign-in page would be the only thing left between them and the lobby.
      isBusy.value = true;

      final entry = await ref
          .read(authControllerProvider.notifier)
          .signInWithPassword(
            emailController.text.trim(),
            passwordController.text.trim(),
          );

      if (!context.mounted) return;

      isBusy.value = false;

      if (!entry.hasError) {
        context.go('/');

        return;
      }

      isSignUpComplete.value = true;
    }

    // Google is a one-tap *account creation* here, so it has to clear the same
    // consent gates as the form CTA — the checkboxes are the terms and the 18+
    // confirmation, not decoration.
    Future<void> signUpGoogle() async {
      if (isBusy.value) return;

      if (!hasAgreedTerms.value || !hasConfirmedAdult.value) {
        errorMessage.value = t.signUp.consentRequired;
        ShakeNotification().dispatch(context);

        return;
      }

      pendingAction.value = .google;
      errorMessage.value = null;
      isEmailTaken.value = false;
      isNicknameTaken.value = false;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInGoogle();

      if (!context.mounted) return;

      isBusy.value = false;

      if (result.hasError) {
        // The user closed the OAuth window — not an error to report.
        if (result.error is SignInCancelledException) return;

        errorMessage.value = _errorMessage(context, result.error);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) ShakeNotification().dispatch(context);
        });

        return;
      }

      // From the sign-up page, so counted as one (EG-871) — a Google account
      // that already had a player here signs in the same way, and is rare.
      ref.read(analyticsProvider).log(AnalyticsEvent.signUp(method: 'google'));

      // The router's onboarding gate takes it from here.
      context.go('/');
    }

    // Signing up with a wallet creates an account, so it clears the same consent
    // gates the form CTA does. The checkboxes are the Terms and the 18+
    // confirmation, not decoration — and a one-tap method must not be the way
    // around them.
    Future<void> signUpWallet() async {
      if (isBusy.value) return;

      if (!hasAgreedTerms.value || !hasConfirmedAdult.value) {
        errorMessage.value = t.signUp.consentRequired;
        isEmailTaken.value = false;
        isNicknameTaken.value = false;
        ShakeNotification().dispatch(context);

        return;
      }

      pendingAction.value = .wallet;
      errorMessage.value = null;
      isEmailTaken.value = false;
      isNicknameTaken.value = false;
      isBusy.value = true;

      final result = await ref
          .read(authControllerProvider.notifier)
          .signInWallet();

      if (!context.mounted) return;

      isBusy.value = false;

      if (result.hasError) {
        if (result.error is WalletSignatureRejectedException) return;

        errorMessage.value = _errorMessage(context, result.error);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) ShakeNotification().dispatch(context);
        });

        return;
      }

      ref.read(analyticsProvider).log(AnalyticsEvent.signUp(method: 'wallet'));

      // The router's onboarding gate takes it from here — a wallet account
      // arrives with a derived placeholder nickname and picks a real one there.
      context.go('/');
    }

    if (isSignUpComplete.value) {
      Future<void> resend() {
        return ref
            .read(authControllerProvider.notifier)
            .resendConfirmation(emailController.text.trim());
      }

      return AuthScaffold(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            const Align(
              alignment: .centerLeft,
              child: AuthStateIcon(icon: Icons.mail_outline),
            ),
            Text(
              t.signUp.verifyTitle,
              style: AppText.display.copyWith(fontSize: 31),
            ),
            const SizedBox(height: 9),
            Text(
              t.signUp.emailSent(email: emailController.text.trim()),
              style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
            ),
            const SizedBox(height: 24),
            AuthResendRow(
              onResend: resend,
              label: t.signUp.resend,
              hint: t.signUp.resendHint,
              countdownLabel: (time) => t.signUp.resendIn(time: time),
            ),
            AuthFooter(
              text: t.signUp.wrongEmail,
              linkLabel: t.signUp.changeIt,
              onTap: () => isSignUpComplete.value = false,
            ),
          ],
        ),
      );
    }

    final canSubmit =
        hasAgreedTerms.value && hasConfirmedAdult.value && !isBusy.value;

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
                  t.signUp.title,
                  style: AppText.display.copyWith(fontSize: 31),
                ),
                const SizedBox(height: 9),
                Text(
                  t.signUp.subtitle,
                  style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
                ),
                const SizedBox(height: 24),
                SocialRow(onGoogle: signUpGoogle),
                WalletButton(
                  label: t.signUp.walletLabel,
                  subtitle: hasWallet ? null : t.methods.walletNoProvider,
                  isBusy: isBusy.value && pendingAction.value == .wallet,
                  onPressed: hasWallet && !isBusy.value ? signUpWallet : null,
                ),
                const OrDivider(),
                // A taken address is said under the e-mail field instead, where
                // the value it is about is (mockup `#signup/taken`).
                if (errorMessage.value != null && !isEmailTaken.value)
                  AuthBanner(message: errorMessage.value!),
                AuthTextField(
                  key: E2eKeys.signUpEmail,
                  label: t.signUp.email,
                  controller: emailController,
                  hint: 'you@example.com',
                  keyboardType: .emailAddress,
                  // `username`, not `email`: the address is what signs in, so it
                  // is the login a password manager files the password under.
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  hasError: isEmailTaken.value,
                  onChanged: (_) {
                    if (!isEmailTaken.value) return;

                    // The refusal was about the old address; left set, its words
                    // would only move up into the banner.
                    isEmailTaken.value = false;
                    errorMessage.value = null;
                  },
                  message: isEmailTaken.value
                      ? _EmailTakenLine(onSignIn: () => context.go('/signin'))
                      : null,
                  validator: (text) {
                    if (text == null || text.isEmpty || !text.contains('@')) {
                      return t.signUp.invalidEmail;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AuthTextField(
                  key: E2eKeys.signUpNickname,
                  label: t.signUp.userName,
                  controller: userNameController,
                  keyboardType: .name,
                  // A nickname, not a username: marked as the login, it is what
                  // the password manager would have saved the password under.
                  autofillHints: const [AutofillHints.nickname],
                  hasError: isNicknameTaken.value,
                  onChanged: (_) {
                    if (!isNicknameTaken.value) return;

                    isNicknameTaken.value = false;
                    errorMessage.value = null;
                  },
                  validator: (text) {
                    if (text == null || text.length < 5 || text.length > 16) {
                      return t.signUp.invalidUserNameLength;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AuthPasswordField(
                  key: E2eKeys.signUpPassword,
                  label: t.signUp.password,
                  controller: passwordController,
                  hint: '8+ characters',
                  showMeter: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (text) {
                    if (text == null || !isPasswordStrong(text)) {
                      return t.signUp.passwordTooWeak;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                AuthPasswordField(
                  key: E2eKeys.signUpConfirmPassword,
                  label: t.signUp.confirmPassword,
                  controller: confirmController,
                  hint: t.signUp.confirmHint,
                  autofillHints: const [AutofillHints.newPassword],
                  // Checked as it is typed once touched, as on the reset page:
                  // a typo here is the one a single box let through and locked
                  // the new account out with (EG-793).
                  autovalidateMode: .onUserInteraction,
                  validator: (text) {
                    if (text != passwordController.text) {
                      return t.signUp.passwordMismatch;
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 19),
                ConsentCheckbox.rich(
                  key: E2eKeys.signUpAgreeTerms,
                  richLabel: t.signUp.agreeTerms(
                    terms: (text) => TextSpan(
                      text: text,
                      style: ConsentCheckbox.linkStyle,
                      recognizer: termsLink,
                    ),
                    privacy: (text) => TextSpan(
                      text: text,
                      style: ConsentCheckbox.linkStyle,
                      recognizer: privacyLink,
                    ),
                  ),
                  isChecked: hasAgreedTerms.value,
                  onChanged: (v) => hasAgreedTerms.value = v,
                ),
                const SizedBox(height: 11),
                ConsentCheckbox(
                  key: E2eKeys.signUpConfirmAdult,
                  label: t.signUp.confirmAdult,
                  isChecked: hasConfirmedAdult.value,
                  onChanged: (v) => hasConfirmedAdult.value = v,
                ),
                const SizedBox(height: 20),
                GoldButton(
                  key: E2eKeys.signUpSubmit,
                  expand: true,
                  onPressed: canSubmit ? submit : null,
                  isBusy: isBusy.value && pendingAction.value == .password,
                  child: Text(t.signUp.signUp),
                ),
                AuthFooter(
                  text: t.signUp.haveAccount,
                  linkLabel: t.signUp.signIn,
                  onTap: () => context.go('/signin'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _errorMessage(BuildContext context, Object? error) {
    final t = context.t.auth.signUp;

    return switch (error) {
      WalletUnavailableException() => t.errorWalletUnavailable,
      WalletRequestPendingException() => t.errorWalletPending,
      WalletNoAccountException() => t.errorWalletNoAccount,
      WalletProviderException() => t.errorWalletProvider,
      WalletSignatureRejectedException() => null,
      ProviderEmailNotVerifiedException() => t.errorProviderEmailNotVerified,
      AccountDisabledException() => t.errorAccountDisabled,
      EmailAlreadyInUseException() => t.errorEmailTaken,
      NicknameAlreadyInUseException() => t.errorNicknameTaken,
      WeakPasswordException() => t.passwordTooWeak,
      TooManyAttemptsException() => t.errorTooManyAttempts,
      NetworkException() => t.errorNetwork,
      ServerException() => t.errorServer,
      SignInCancelledException() => null,
      _ => t.errorUnknown,
    };
  }
}

/// "That e-mail is already registered. Sign in instead" under the e-mail box
/// (mockup `.fld-msg`): the message in red, the way out in gold.
class _EmailTakenLine extends StatelessWidget {
  const _EmailTakenLine({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final t = context.t.auth.signUp;
    final style = AppText.caption.copyWith(
      fontSize: 12.5,
      height: 1.45,
      color: Palette.red,
    );

    return Wrap(
      spacing: 4,
      crossAxisAlignment: .center,
      children: [
        Text(t.errorEmailTaken, style: style),
        InkWell(
          borderRadius: AppRadii.brSm,
          onTap: onSignIn,
          child: Text(
            t.errorEmailTakenAction,
            style: style.copyWith(
              fontWeight: FontWeight.w700,
              color: Palette.yellow,
            ),
          ),
        ),
      ],
    );
  }
}
