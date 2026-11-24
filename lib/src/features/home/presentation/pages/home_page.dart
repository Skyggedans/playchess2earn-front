import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/home/application/home_marketing_provider.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/promotions/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The Home/Lobby page: hero, create-game rail + lobby, why-play, live games,
/// stats, then the full-width mission band and footer.
class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Null while the session is still resolving. The hero greets without a
    // name rather than borrowing the mockup's.
    final nickname = ref.watch(currentUserProvider).value?.nickname;

    final balanceAsync = ref.watch(walletBalanceProvider);

    // Null until the wallet has answered. A balance on its way is not a zero:
    // judged as one, every staked game and every boost read as short until it
    // arrived (EG-772).
    final available = balanceAsync.value?.availableUsd;

    final isBalanceFailed =
        available == null && balanceAsync.hasError && !balanceAsync.isLoading;

    // Offered only for a read that failed, which is how the form and the boost
    // tell a failure from a balance still loading.
    final retryBalance = isBalanceFailed
        ? () => ref.invalidate(walletBalanceProvider)
        : null;

    // Once the wallet has answered: a form still on its default stake opens
    // free for a signed-in player who cannot cover it. Not while it loads, and
    // not for a guest, who has no wallet. After the frame, since a provider
    // may not be written while this builds.
    useEffect(() {
      if (available == null || nickname == null) return null;

      unawaited(
        Future.microtask(() {
          if (!context.mounted) return;

          ref.read(newGameDraftProvider.notifier).fitBalance(available);
        }),
      );

      return null;
    }, [available, nickname]);

    final isMarketingExpanded = ref.watch(marketingSectionsExpandedProvider);

    // `.hp` runs its own cap and gutter ladder, narrower than the shared one.
    final windowWidth = MediaQuery.sizeOf(context).width;

    // Anchors for the footer's in-page entries. The page owns them because a
    // footer cannot scroll to a section it does not hold a handle on.
    final railKey = useMemoized(GlobalKey.new);
    final lobbyKey = useMemoized(GlobalKey.new);

    void scrollTo(GlobalKey key) {
      final target = key.currentContext;

      if (target == null) return;

      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
    }

    void followFooter(HomeFooterDestination destination) {
      switch (destination) {
        case .lobby:
          scrollTo(lobbyKey);
        case .createGame:
          scrollTo(railKey);
        case .fairPlay:
          // The explainer, not the player's own stats further down, which say
          // nothing about fair play (EG-772).
          const FairPlayRoute().go(context);
        case .aboutMission:
          // The landing is the "about the project" page, and tells the story
          // the mission band here only opens.
          const WelcomeRoute().go(context);
        case .tournaments:
          const TournamentsRoute().go(context);
        case .watchLive:
          const WatchRoute().go(context);
        case .puzzles:
          const PuzzlesRoute().go(context);
        case .variantsGuide:
          const VariantsGuideRoute().go(context);
        case .careers:
          const CareersRoute().go(context);
        case .blog:
          const BlogRoute().go(context);
        case .responsiblePlay:
          // A section of the settings shell rather than a route of its own —
          // the same path create_game and the deposit step already use.
          context.go('/settings/responsible-play');
        case .amlKyc:
          const VerificationRoute().go(context);
        case .jurisdictions:
          const EligibleJurisdictionsRoute().go(context);
        case .terms:
          const TermsRoute().go(context);
        case .privacy:
          const PrivacyRoute().go(context);
        // The page, not the chat — as the landing's footer has it.
        case .contact:
          const ContactRoute().go(context);
      }
    }

    // The shortfall, when the caller knows one, pre-fills the deposit field
    // so the user is asked for the amount that unblocks them.
    void addFunds(double? shortfall) =>
        WalletDepositRoute(amount: shortfall).push<void>(context);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            // Centered content column (`.hp`) — the shared content cap + inset.
            PageContent(
              top: 0,
              bottom: AppLayout.homeBottomPaddingFor(windowWidth),
              maxWidth: AppLayout.homeMaxWidthFor(windowWidth),
              sidePadding: AppLayout.homeSidePaddingFor(windowWidth),
              // The mockup stacks the hero + form/lobby into one column
              // all the way up to a laptop and only then puts the form
              // beside the lobby — a tablet gets the stack, by design.
              //
              // The window decides it, not this column: `.hp-grid` is a
              // viewport rule, and read against the column inside the cap the
              // stack ran on to 1032.
              child: AdaptiveWindow(
                at: Breakpoints.laptop,
                narrow: (_) => _HomeContent(
                  onHowItWorks: () => const FairPlayRoute().go(context),
                  onCreateGame: () => scrollTo(railKey),
                  railKey: railKey,
                  lobbyKey: lobbyKey,
                  nickname: nickname,
                  isStacked: true,
                  balance: available,
                  onAddFunds: addFunds,
                  onRetryBalance: retryBalance,
                  isMarketingExpanded: isMarketingExpanded,
                  onToggleMarketing: ref
                      .read(marketingSectionsExpandedProvider.notifier)
                      .toggle,
                ),
                wide: (_) => _HomeContent(
                  onHowItWorks: () => const FairPlayRoute().go(context),
                  onCreateGame: () => scrollTo(railKey),
                  railKey: railKey,
                  lobbyKey: lobbyKey,
                  nickname: nickname,
                  isStacked: false,
                  balance: available,
                  onAddFunds: addFunds,
                  onRetryBalance: retryBalance,
                  isMarketingExpanded: isMarketingExpanded,
                  onToggleMarketing: ref
                      .read(marketingSectionsExpandedProvider.notifier)
                      .toggle,
                ),
              ),
            ),
            if (isMarketingExpanded) const MissionBlock(),
            FooterBlock(onFollow: followFooter),
          ],
        ),
      ),
    );
  }
}

/// The centered content column: hero, the form/lobby grid, then the why-play,
/// live and stats blocks. [_isStacked] collapses the hero and grid into a single
/// column on narrow windows.
///
/// [_isMarketingExpanded] folds away the pitch — why-play here, the mission band
/// on the page itself. The live block, the performance block and the footer are
/// never hidden: one is live content, one is the player's own data rather than
/// a pitch, and the last is navigation.
class _HomeContent extends StatelessWidget {
  const _HomeContent({
    required this._onHowItWorks,
    required this._onCreateGame,
    required this._railKey,
    required this._lobbyKey,
    required this._nickname,
    required this._isStacked,
    required this._balance,
    required this._onAddFunds,
    required this._onRetryBalance,
    required this._isMarketingExpanded,
    required this._onToggleMarketing,
  });

  final VoidCallback _onHowItWorks;
  final VoidCallback _onCreateGame;
  final GlobalKey _railKey;
  final GlobalKey _lobbyKey;
  final String? _nickname;
  final bool _isStacked;
  final double? _balance;
  final ValueChanged<double?> _onAddFunds;
  final VoidCallback? _onRetryBalance;
  final bool _isMarketingExpanded;
  final VoidCallback _onToggleMarketing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        HeroBlock(nickname: _nickname, stacked: _isStacked),
        LobbyBlock(
          railKey: _railKey,
          lobbyKey: _lobbyKey,
          balance: _balance,
          stacked: _isStacked,
          onAddFunds: _onAddFunds,
          onRetryBalance: _onRetryBalance,
          onHowItWorks: _onHowItWorks,
          onCreateGame: _onCreateGame,
        ),
        // The first live promotion, if any (EG-815); nothing otherwise.
        const PromotionsTeaser(),
        MarketingToggle(
          isExpanded: _isMarketingExpanded,
          onToggle: _onToggleMarketing,
        ),
        if (_isMarketingExpanded) const WhyPlayBlock(),
        const LiveBlock(),
        const StatsBlock(),
      ],
    );
  }
}
