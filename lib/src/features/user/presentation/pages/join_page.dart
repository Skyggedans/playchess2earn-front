import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/referral_claim_provider.dart';
import 'package:playchess2earn/src/features/user/application/referral_provider.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';

/// The `/join/{code}` landing: records the visit, then sends the visitor
/// somewhere useful. Deliberately has no design of its own — it is a junction,
/// not a page, and lingering here would only delay the thing they clicked for.
///
/// Signed in, the code is claimed straight away. Signed out, it is stashed and
/// redeemed after signup — see [ReferralClaim] for why that indirection exists.
class JoinPage extends ConsumerStatefulWidget {
  const JoinPage({super.key, required this.code});

  final String code;

  @override
  ConsumerState<JoinPage> createState() => _JoinPageState();
}

/// Stateful rather than hooks: this fires exactly one navigation for the life
/// of the route and must not re-fire on rebuild, which `initState` gives and a
/// `useEffect` keyed on nothing only approximates.
class _JoinPageState extends ConsumerState<JoinPage> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) => _handle());
  }

  Future<void> _handle() async {
    final code = widget.code.toUpperCase();
    final actions = ref.read(referralActionsProvider.notifier);

    // Fire-and-forget: the funnel's top stage is never worth a wait.
    unawaited(actions.recordVisit(code));

    final isValid = await _isValidCode(code);

    if (!mounted) return;

    if (!isValid) {
      context.go('/');

      return;
    }

    final user = await ref.read(currentUserProvider.future);

    if (!mounted) return;

    if (user == null) {
      await ref.read(pendingReferralLocalDataSourceProvider).write(code);

      if (!mounted) return;

      context.go('/signup');

      return;
    }

    try {
      await actions.claim(code);
    } catch (_) {
      // Already attributed, self-referral, or the window has closed. The tab
      // shows the truth either way, so there is nothing to say here.
    }

    if (!mounted) return;

    context.go('/@me/referrals');
  }

  /// Discards a garbage code before it can be stashed — otherwise a typo would
  /// sit in preferences and retry against every future signup.
  Future<bool> _isValidCode(String code) async {
    try {
      await ref.read(referralPreviewProvider(code).future);

      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: PfSpinner()));
  }
}
