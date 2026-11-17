import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_right_rail.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The full-bleed split-screen shell for every auth page (mockup `.auth-split`):
/// the form pane on the left, the decorative [AuthRightRail] on the right. There
/// is no app bar — this deliberately renders outside the app shell. Below the
/// tablet breakpoint the rail is dropped and the pane goes single-column.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width <= Breakpoints.desktop;

    return Scaffold(
      backgroundColor: Palette.navy1,
      body: SafeArea(
        child: isCompact
            ? _AuthPane(isCompact: true, child: child)
            : Row(
                children: [
                  Expanded(flex: 46, child: _AuthPane(child: child)),
                  const Expanded(flex: 54, child: AuthRightRail()),
                ],
              ),
      ),
    );
  }
}

class _AuthPane extends StatelessWidget {
  const _AuthPane({required this.child, this.isCompact = false});

  final Widget child;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final horizontal = isCompact ? 28.0 : 56.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontal, 30, horizontal, 26),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          const Align(alignment: .centerLeft, child: MainLogo()),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 404),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 404),
              child: const AuthLegalNote(),
            ),
          ),
        ],
      ),
    );
  }
}

/// The small 18+/jurisdictions footnote under the form (mockup `.auth-legal`).
///
/// All three spans are links: "Eligible jurisdictions" to the published list,
/// Terms and Privacy to the two documents.
///
/// A [HookWidget] because a [TextSpan.recognizer] has to be disposed, and a
/// StatelessWidget has nowhere to do it.
class AuthLegalNote extends HookWidget {
  const AuthLegalNote({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.auth.legal;
    final jurisdictions = useMemoized(TapGestureRecognizer.new);
    final terms = useMemoized(TapGestureRecognizer.new);
    final privacy = useMemoized(TapGestureRecognizer.new);

    useEffect(() {
      return () {
        jurisdictions.dispose();
        terms.dispose();
        privacy.dispose();
      };
    }, const []);

    jurisdictions.onTap = () => context.go('/eligible-jurisdictions');
    terms.onTap = () => context.go('/terms');
    privacy.onTap = () => context.go('/privacy');

    final baseStyle = AppText.captionFaint.copyWith(
      fontSize: 11.5,
      height: 1.55,
    );

    final linkStyle = baseStyle.copyWith(
      color: Palette.inkDim,
      decoration: .underline,
      decorationColor: Palette.line,
    );

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(
            text: t.jurisdictions,
            style: linkStyle,
            recognizer: jurisdictions,
          ),
          const TextSpan(text: ' · '),
          TextSpan(text: t.terms, style: linkStyle, recognizer: terms),
          const TextSpan(text: ' · '),
          TextSpan(text: t.privacy, style: linkStyle, recognizer: privacy),
        ],
      ),
    );
  }
}
