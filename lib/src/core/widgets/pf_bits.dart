import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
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

/// A card body that failed to load, with the way out.
///
/// The distinction [PfMuted] cannot draw. Eight cards across three features
/// rendered a refused request as a bare muted line, so the only escape from a
/// dropped connection was reopening the tab — while the rating card and the
/// games table beside them had had a retry since September.
///
/// [onRetry] is what makes it worth its own name; without one this is a
/// [PfMuted] and should be written as one.
class PfError extends StatelessWidget {
  const PfError(
    this.message, {
    super.key,
    required this.onRetry,
    this.retryLabel,
  });

  final String message;
  final VoidCallback onRetry;

  /// Overrides the shared "Try again" for a screen whose copy says otherwise.
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: message,
      icon: Icons.cloud_off_rounded,
      action: GhostButton(
        onPressed: onRetry,
        child: Text(retryLabel ?? context.t.user.profile.recentGames.retry),
      ),
      padding: const EdgeInsets.symmetric(vertical: 26),
    );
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
