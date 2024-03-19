import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/user/user.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class UserAccountButton extends ConsumerWidget {
  const UserAccountButton({super.key});

  String _getLabelForItem(BuildContext context, _UserMenuItem item) =>
      switch (item) {
        _UserMenuItem.signOut => context.l10n.mainMenu_signOut,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(authControllerProvider);

    return authUserAsync.maybeWhen(
      data: (authUser) => authUser != null
          ? PopUpMenu(
              customButton: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const UserAvatar(),
                  const Spacer6(),
                  Text(authUser.nickname),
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
      orElse: () => _SignInButton(),
    );
  }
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
