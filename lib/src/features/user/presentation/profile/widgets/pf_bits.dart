import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Small chrome shared by the profile tabs (the mockup's `profile-bits.jsx`),
/// sitting alongside [PfCard].

/// A centred muted line — the empty / error placeholder inside a card body.
class PfMuted extends StatelessWidget {
  const PfMuted(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(
          text,
          style: AppText.bodyBold.copyWith(color: Palette.inkDim),
        ),
      ),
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
