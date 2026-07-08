import 'package:flexible_dropdown/flexible_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

class UserAccountButton extends ConsumerWidget {
  const UserAccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(authControllerProvider);

    return authUserAsync.maybeWhen(
      data: (authUser) => authUser != null
          ? FlexibleDropdown(
              animationType: .scaleY,
              animationAlignment: Alignment.topRight,
              barrierShape: .headerTrans,
              duration: const Duration(milliseconds: 200),
              overlayChild: const _UserMenuCard(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                child: Row(
                  mainAxisSize: .min,
                  spacing: 8,
                  children: [
                    TileAvatar(name: authUser.nickname, size: 32),
                    Text(authUser.nickname, style: AppText.bodyBold),
                    const Icon(
                      Icons.arrow_drop_down,
                      size: 16,
                      color: Palette.inkDim,
                    ),
                  ],
                ),
              ),
            )
          : _SignInButton(),
      orElse: () => _SignInButton(),
    );
  }
}

class _UserMenuCard extends ConsumerWidget {
  const _UserMenuCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final location = router.routerDelegate.currentConfiguration.uri.path;
    final menu = context.t.auth.userMenu;
    final profileLocation = const MyProfileRoute().location;

    void close() => Navigator.of(context).pop();

    return DropdownCard(
      width: 270,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          _MenuRow(
            icon: Icons.person,
            label: menu.profile,
            active: location == profileLocation,
            onTap: () {
              close();
              router.go(profileLocation);
            },
          ),
          _MenuRow(icon: Icons.mail, label: menu.inbox, onTap: close),
          _MenuRow(icon: Icons.settings, label: menu.preferences, onTap: close),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            color: Palette.line,
          ),
          _MenuRow(
            icon: Icons.logout,
            label: menu.signOut,
            onTap: () async {
              close();
              await ref.read(authControllerProvider.notifier).signOut();

              // Leave any private page for home on a deliberate sign-out — the
              // router guard would bounce us anyway, but going home directly
              // avoids the "please sign in" prompt meant for forced logouts.
              router.go(const HomeRoute().location);
            },
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this._icon,
    required this._label,
    required this._onTap,
    this._active = false,
  });

  final IconData _icon;
  final String _label;
  final VoidCallback _onTap;
  final bool _active;

  @override
  Widget build(BuildContext context) {
    final foreground = _active ? Palette.onPrimary : Palette.ink;

    return InkWell(
      borderRadius: BorderRadius.circular(9),
      hoverColor: Palette.navy3,
      onTap: _onTap,
      child: Ink(
        decoration: _active
            ? BoxDecoration(
                gradient: primaryGradient,
                borderRadius: BorderRadius.circular(9),
              )
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              _icon,
              size: 18,
              color: _active ? Palette.onPrimary : Palette.yellow,
            ),
            Text(_label, style: AppText.bodyBold.copyWith(color: foreground)),
          ],
        ),
      ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      icon: const Icon(Icons.login),
      label: Text(context.t.auth.signIn.signIn),
      onPressed: () {
        const SignInRoute().push<void>(context);
      },
    );
  }
}
