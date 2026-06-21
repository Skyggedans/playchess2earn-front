import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The panel shell shared by the analysis cards — matches the other game-page
/// blocks (navy fill, hairline border, medium radius).
class AnalysisCard extends StatelessWidget {
  const AnalysisCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: .antiAlias,
      padding: padding,
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: child,
    );
  }
}
