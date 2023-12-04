import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/auth_controller_provider.dart';
import 'package:playchess2earn/src/providers/auth_user_provider.dart';
import 'package:playchess2earn/src/screens/screens.dart';
import 'package:playchess2earn/src/utils/l10n_extension.dart';

class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TextButton(
          onPressed: () {},
          child: Text(context.l10n.mainMenu$play),
        ),
        const SizedBox(
          width: 50,
        ),
        TextButton(
          onPressed: () {},
          child: Text(context.l10n.mainMenu$learn),
        ),
        const SizedBox(
          width: 50,
        ),
        TextButton(
          onPressed: () {},
          child: Text(context.l10n.mainMenu$watch),
        ),
        const SizedBox(
          width: 50,
        ),
        TextButton(
          onPressed: () {},
          child: Text(context.l10n.mainMenu$community),
        ),
        const SizedBox(
          width: 50,
        ),
        TextButton(
          onPressed: () {},
          child: Text(context.l10n.mainMenu$more),
        ),
        const SizedBox(
          width: 100,
        ),
        _LoggedInUserButton(),
      ],
    );
  }
}

class _LoggedInUserButton extends ConsumerWidget {
  void _showPopup(
    BuildContext context,
    void Function() onSignOut,
  ) async {
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final left = offset.dx;
    final top = offset.dy + renderBox.size.height;
    final right = left + renderBox.size.width;

    await showMenu<int>(
      color: Theme.of(context).colorScheme.secondary,
      context: context,
      shape: const BeveledRectangleBorder(),
      position: RelativeRect.fromLTRB(
        left,
        top,
        right,
        0.0,
      ),
      items: [
        PopupMenuItem<int>(
          value: 0,
          height: 20,
          onTap: onSignOut,
          child: const Row(
            children: [
              Icon(
                Icons.logout,
                size: 20,
              ),
              SizedBox(
                width: 10,
              ),
              Text('Sign out'),
            ],
          ),
        ),
        PopupMenuItem<int>(
          value: 0,
          height: 20,
          onTap: onSignOut,
          child: const Row(
            children: [
              Icon(
                Icons.logout,
                size: 20,
              ),
              SizedBox(
                width: 10,
              ),
              Text('Settings'),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authUserProvider);
    final authController = ref.watch(authControllerProvider.notifier);

    return switch (authUser) {
      AsyncData(:final value) => value != null
          ? InkWell(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipOval(
                    child: SizedBox(
                      height: 30,
                      width: 30,
                      child: value.photoUrl != null
                          ? Image.network(value.photoUrl!)
                          : const Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    value.nickname ?? '',
                  ),
                ],
              ),
              onTap: () => _showPopup(context, authController.signOut),
            )
          : _SignInButton(),
      AsyncLoading() => _SignInButton(),
      _ => const SizedBox.shrink(),
    };
  }
}

class _SignInButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authController = ref.watch(authControllerProvider.notifier);

    return TextButton.icon(
      icon: const Icon(Icons.login),
      label: const Text(
        'Sign in',
      ),
      onPressed: () => showSignInDialog(context, authController.signInGoogle),
      // onTap: () => showSignInDialog(context, authController.signInGoogle),
    );
  }
}
