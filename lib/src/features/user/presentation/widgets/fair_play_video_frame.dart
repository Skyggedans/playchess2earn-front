import 'package:flutter/widgets.dart';

/// The native half: no iframe off the web, so nothing is drawn. The poster
/// never builds it there — a tap opens the watch page instead.
class FairPlayVideoFrame extends StatelessWidget {
  const FairPlayVideoFrame({super.key, required this.src});

  final String src;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
