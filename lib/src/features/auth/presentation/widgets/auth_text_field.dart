import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/password_strength.dart';

/// A labelled text field matching the mockup `.fld`: an uppercase label row with
/// an optional trailing link (e.g. "Forgot password?"), a rounded navy input
/// with a gold focus ring, and an error line below. Wraps [TextFormField] so the
/// enclosing [Form]/`validator` flow keeps working.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
    this.trailingLink,
    this.suffix,
    this.autofillHints,
    this.textInputAction,
    this.onFieldSubmitted,
    this.onChanged,
    this.autovalidateMode,
    this.message,
    this.hasError = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;
  final Widget? trailingLink;
  final Widget? suffix;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;

  /// Called on every edit — how a page clears a server error about the value
  /// the moment the user starts changing it.
  final void Function(String)? onChanged;

  final AutovalidateMode? autovalidateMode;

  /// A line under the box about this field's value (mockup `.fld-msg`) — the
  /// server's answer about it, which a validator cannot give.
  final Widget? message;

  /// The server refused this value (a wrong password, a taken e-mail): the box
  /// is outlined red (mockup `.fld.error`), with the words left to the banner or
  /// [message]. A validator's own error still shows its line as before.
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final inputTheme = Theme.of(context).inputDecorationTheme;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          crossAxisAlignment: .end,
          children: [
            Text(
              label.toUpperCase(),
              style: AppText.label.copyWith(letterSpacing: .8),
            ),
            ?trailingLink,
          ],
        ),
        const SizedBox(height: 7),
        // Fill / border / hover / cursor all come from the global
        // inputDecorationTheme (dark_theme.dart) — do not re-set them here.
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          onChanged: onChanged,
          autovalidateMode: autovalidateMode,
          style: AppText.body.copyWith(fontSize: 15, color: Palette.ink),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffix,
            suffixIconConstraints: const BoxConstraints(minWidth: 44),
            // The theme's error outline on the ordinary borders, not an
            // errorText: that would add an empty line under the box and clash
            // with the validator's own message.
            enabledBorder: hasError ? inputTheme.errorBorder : null,
            focusedBorder: hasError ? inputTheme.focusedErrorBorder : null,
          ),
        ),
        if (message != null) ...[const SizedBox(height: 7), message!],
      ],
    );
  }
}

/// [AuthTextField] with a show/hide eye toggle and, when [showMeter] is set, a
/// live strength meter + criteria checklist (mockup `PasswordFld`).
class AuthPasswordField extends HookWidget {
  const AuthPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.trailingLink,
    this.showMeter = false,
    this.textInputAction,
    this.onFieldSubmitted,
    this.onChanged,
    this.autovalidateMode,
    this.autofillHints,
    this.hasError = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? Function(String?)? validator;
  final Widget? trailingLink;
  final bool showMeter;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;
  final void Function(String)? onChanged;
  final AutovalidateMode? autovalidateMode;
  final Iterable<String>? autofillHints;

  /// See [AuthTextField.hasError].
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final isObscured = useState(true);

    // Rebuild as the user types so the meter tracks the current value.
    useListenable(controller);

    return Column(
      crossAxisAlignment: .start,
      children: [
        AuthTextField(
          label: label,
          controller: controller,
          hint: hint,
          validator: validator,
          trailingLink: trailingLink,
          obscureText: isObscured.value,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          onChanged: onChanged,
          autovalidateMode: autovalidateMode,
          autofillHints: autofillHints,
          hasError: hasError,
          suffix: IconButton(
            onPressed: () => isObscured.value = !isObscured.value,
            icon: Icon(
              isObscured.value
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 18,
              color: Palette.inkFaint,
            ),
            // Compact: without shrinkWrap the 48px min tap target makes the
            // password field taller than the icon-less e-mail field. shrinkWrap +
            // zero padding keep the eye from inflating the row height.
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44),
            splashRadius: 18,
          ),
        ),
        if (showMeter && controller.text.isNotEmpty) ...[
          const SizedBox(height: 9),
          _PasswordMeter(password: controller.text),
        ],
      ],
    );
  }
}

class _PasswordMeter extends StatelessWidget {
  const _PasswordMeter({required this.password});

  final String password;

  Color _barColor(int score) => switch (score) {
    1 => Palette.red,
    2 => Palette.yellow,
    _ => Palette.green,
  };

  @override
  Widget build(BuildContext context) {
    final score = passwordScore(password);
    final fill = _barColor(score);

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            for (final i in Iterable<int>.generate(3)) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < score ? fill : Palette.navy3,
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        for (final criterion in PasswordCriterion.values)
          _CriterionRow(
            label: _criterionLabel(context, criterion),
            isMet: criterion.isSatisfiedBy(password),
          ),
      ],
    );
  }

  String _criterionLabel(BuildContext context, PasswordCriterion criterion) {
    final t = context.t.auth.passwordCriteria;

    return switch (criterion) {
      .length => t.length,
      .letterCase => t.mixedCase,
      .number => t.number,
    };
  }
}

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({required this.label, required this.isMet});

  final String label;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 15,
            height: 15,
            alignment: .center,
            decoration: BoxDecoration(
              shape: .circle,
              color: isMet ? Palette.green.withValues(alpha: .16) : null,
              border: Border.all(
                color: isMet
                    ? Palette.green.withValues(alpha: .45)
                    : Palette.line,
              ),
            ),
            child: Icon(
              Icons.check,
              size: 9,
              color: isMet ? Palette.green : Colors.transparent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppText.caption.copyWith(
              fontSize: 12.5,
              color: isMet ? Palette.inkDim : Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}
