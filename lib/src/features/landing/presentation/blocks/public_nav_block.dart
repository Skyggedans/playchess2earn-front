import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The landing's public top bar. `/welcome` is the only full-bleed page (drawn
/// without [MainScaffold]), so this stands in for the shell's [AppBar] — and
/// mirrors it: the shared gold-vector [MainLogo] on the left, which leads to
/// the lobby, the [UserAccountButton] on the right — "Sign in" for a guest, the
/// account for a member — the same [AppLayout.appBarHeight] and edge-to-edge
/// surface. Reuses those widgets rather than restyled copies so it can't drift
/// from the standard bar.
class PublicNav extends StatelessWidget {
  const PublicNav({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppLayout.appBarHeight,
      child: ColoredBox(
        color: context.appColors.backgroundSwatch.shade500,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [MainLogo(), Spacer(), UserAccountButton()]),
        ),
      ),
    );
  }
}
