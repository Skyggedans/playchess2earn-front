import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class MainScaffold extends ConsumerWidget {
  const MainScaffold({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
    final authUser = ref.watch(authControllerProvider);
    final isLoggedIn = authUser.value != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.appColors.backgroundSwatch.shade500,
        leading: currentLocation == '/' ? null : const _BackButton(),
        title: GestureDetector(
          onTap: () => router.go('/'),
          child: Text(
            context.l10n.appTitle,
            style: TextStyle(
              color: context.colorScheme.primary,
            ),
          ),
        ),
        toolbarHeight: 40,
        actions: [
          const MainMenu(),
          const SizedBox(
            width: 100,
          ),
          if (isLoggedIn) ...[
            const MainIcons(),
            const Spacer10(),
          ],
          const UserAccountButton(),
          const Spacer10(),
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

class _BackButton extends ConsumerWidget {
  const _BackButton({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    if (!router.canPop()) {
      return const SizedBox.shrink();
    }

    assert(debugCheckHasMaterialLocalizations(context));

    return IconButtonTheme(
      data: IconButtonThemeData(
        style: context.theme.iconButtonTheme.style!.copyWith(
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          iconSize: const WidgetStatePropertyAll(16),
        ),
      ),
      child: IconButton(
        icon: const BackButtonIcon(),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () {
          if (kIsWeb) {
            navigateBack();
          } else {
            router.pop();
          }
        },
      ),
    );
  }
}
