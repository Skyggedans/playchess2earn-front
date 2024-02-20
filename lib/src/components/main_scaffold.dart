import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class MainScaffold extends StatelessWidget {
  const MainScaffold({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.appColors.backgroundSwatch.shade500,
        title: Text(
          context.l10n.appTitle,
          style: TextStyle(
            color: context.colorScheme.primary,
          ),
        ),
        toolbarHeight: 40,
        actions: const [
          MainMenu(),
          Spacer10(),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.2],
            colors: [
              context.appColors.backgroundSwatch.shade500,
              context.appColors.backgroundSwatch.shade600,
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}
