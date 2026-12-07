import 'package:flutter/widgets.dart';

/// The native half: no iframe off the web, so nothing is drawn.
class KickstarterEmbedFrame extends StatelessWidget {
  const KickstarterEmbedFrame({super.key, required this.src});

  final String src;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
