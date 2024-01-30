import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/context_extension.dart';

class MainMenu extends ConsumerWidget {
  const MainMenu({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 40,
      child: IconButtonTheme(
        data: IconButtonThemeData(
          style: context.theme.iconButtonTheme.style!.copyWith(
            overlayColor: const MaterialStatePropertyAll(Colors.transparent),
            iconSize: const MaterialStatePropertyAll(16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () {},
              child: Text(context.l10n.mainMenu_play),
            ),
            const SizedBox(
              width: 50,
            ),
            TextButton(
              onPressed: () {},
              child: Text(context.l10n.mainMenu_learn),
            ),
            const SizedBox(
              width: 50,
            ),
            TextButton(
              onPressed: () {},
              child: Text(context.l10n.mainMenu_watch),
            ),
            const SizedBox(
              width: 50,
            ),
            TextButton(
              onPressed: () {},
              child: Text(context.l10n.mainMenu_community),
            ),
            const SizedBox(
              width: 50,
            ),
            TextButton(
              onPressed: () {},
              child: Text(context.l10n.mainMenu_more),
            ),
            const SizedBox(
              width: 100,
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.search),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.mail),
            ),
            _SignedInUserButton(),
          ],
        ),
      ),
    );
  }
}

class _SignedInUserButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authControllerProvider);

    return switch (authUser) {
      AsyncData(:final value) => value != null
          ? PopUpMenu(
              customButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AvatarIcon(),
                  const Spacer6(),
                  Text(value.nickname),
                ],
              ),
              items: _UserMenuItem.values,
              itemBuilder: (context, item) {
                return Text(
                  _getLabelForItem(context, item),
                  style: const TextStyle(
                    fontSize: 14,
                  ),
                );
              },
              dropdownDirection: DropdownDirection.left,
              dropdownWidth: 150,
              onItemSelected: (item) async {
                switch (item) {
                  case _UserMenuItem.signOut:
                    {
                      await ref.read(authControllerProvider.notifier).signOut();
                    }
                  default:
                }
              },
            )
          : _SignInButton(),
      _ => _SignInButton(),
    };
  }

  String _getLabelForItem(BuildContext context, _UserMenuItem item) =>
      switch (item) {
        _UserMenuItem.signOut => context.l10n.mainMenu_signOut,
      };
}

class _SignInButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return TextButton.icon(
      icon: const Icon(Icons.login),
      label: Text(context.l10n.mainMenu_signIn),
      onPressed: () {
        router.go('/signin');
      },
    );
  }
}

enum _UserMenuItem {
  signOut,
}
