import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The fair-play flow's page frame (the mockup's `FpbShell`): brand bar with a
/// Log out button over a single centred column.
///
/// Shared by the lockout page and the appeal screen, which are two halves of
/// one conversation and must not drift apart. Both render outside
/// [MainScaffold] — the lockout because the gate replaces the shell, the appeal
/// because it has to stay reachable while that gate is up — so the chrome
/// cannot come from the app bar and lives here instead.
///
/// Modelled on the auth pages' scaffold rather than imported from it, since
/// that one hardcodes the auth rail and legal note.
class LockoutShell extends ConsumerWidget {
  const LockoutShell({
    super.key,
    required this._children,
    this._maxWidth = 760,
  });

  final List<Widget> _children;

  /// The column cap. The lockout reads as one narrow column; the appeal screen
  /// widens to fit its reviewer rail beside the form (the mockup's `wide`).
  final double _maxWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Palette.navy1,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 60),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _maxWidth),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      const MainLogo(),
                      const Spacer(),
                      GhostButton(
                        onPressed: () => signOutCurrentUserFromWidget(ref),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        child: Text(
                          context.t.user.lockout.logOut,
                          style: AppText.captionStrong,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  ..._children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
