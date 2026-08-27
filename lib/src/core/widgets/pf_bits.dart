import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';

/// Small chrome shared by the card-based tabs — profile, wallet, settings —
/// (the mockup's `profile-bits.jsx`), sitting alongside [PfCard].

/// A centred muted line — the empty / error placeholder inside a card body.
///
/// Kept as a name because eight profile call sites read better for it, but the
/// shape now comes from [EmptyState.line]: this was the app's de-facto shared
/// empty state, and it should not be a second, quietly diverging definition of
/// one.
///
/// Note what it cannot say. A bare line has no room for a reason or a way out,
/// which is why several of its call sites use it for BOTH "nothing here" and
/// "this failed to load". Where that distinction matters, reach for [EmptyState]
/// directly instead of passing this different words.
class PfMuted extends StatelessWidget {
  const PfMuted(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return EmptyState.line(text);
  }
}

/// The bare loading indicator; wrap it yourself when the surrounding widget
/// already supplies padding (see [PfCardSpinner] for the card-body variant).
class PfSpinner extends StatelessWidget {
  const PfSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 26,
      height: 26,
      child: CircularProgressIndicator(strokeWidth: 2.4, color: Palette.yellow),
    );
  }
}

/// A [PfSpinner] padded and centred to fill a card body while it loads.
class PfCardSpinner extends StatelessWidget {
  const PfCardSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Center(child: PfSpinner()),
    );
  }
}
