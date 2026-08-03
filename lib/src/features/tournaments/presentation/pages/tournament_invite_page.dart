import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';

/// The landing for a `/t/{code}` invite link.
///
/// Resolves the short code to the tournament it names and hands the token
/// along, so a private event opens for whoever was given the link and for
/// nobody who guessed the id. Kept as its own route rather than a redirect
/// because resolving the code is a round trip, and a router redirect cannot
/// await one.
class TournamentInvitePage extends HookConsumerWidget {
  const TournamentInvitePage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = useState<String?>(null);

    useEffect(() {
      var isDisposed = false;

      Future<void> resolve() async {
        try {
          final id = await ref
              .read(resolveTournamentCodeUseCaseProvider)
              .call(code);

          if (isDisposed || !context.mounted) return;

          TournamentRoute(id, invite: code).go(context);
        } catch (_) {
          if (!isDisposed) {
            error.value = context.t.tournaments.errors.notFound;
          }
        }
      }

      resolve();

      return () => isDisposed = true;
    }, [code]);

    return ColoredBox(
      color: Palette.navy1,
      child: Center(
        child: error.value == null
            ? const CircularProgressIndicator()
            : Text(error.value!, style: AppText.bodyDim),
      ),
    );
  }
}
