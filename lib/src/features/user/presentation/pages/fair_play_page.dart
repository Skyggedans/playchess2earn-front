import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/home/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/due_process_card.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/fair_play_video_poster.dart';

/// What fair play actually is here: why paid play is checked, what the server
/// does on every puzzle session, what a paid move carries and how it is used,
/// that payouts follow a review, what is kept and what the player agrees to —
/// then how a case is decided and what a confirmed case pays back.
///
/// The puzzle hub's banner says "How it works" and this is where it leads. The
/// copy is held to what the system does — every claim on this page has a
/// service behind it — and it deliberately stops short of the mockup's "caught
/// cheating = instant full refund": a refund follows a verdict, and a verdict
/// takes as long as a panel takes.
///
/// The server card is the puzzle server's: moves validated, solution withheld,
/// time on the server clock — all that free and rated play gets. The paid-mode
/// cards describe consent version 1 (EG-825) and only what is live with it:
/// move telemetry (EG-821), payouts after review (EG-824) and refusal with an
/// appeal. Nothing about a camera, a microphone or the screen appears until the
/// service behind it does (EG-820, version 2). Cases, panels and refunds are the
/// chess game's machinery — a refused puzzle payout joins the same Tribunal —
/// so the two cards that describe them sit under a heading that says so rather
/// than letting a puzzle player read a chess promise as their own.
///
/// The middle card is the Reputation tab's [DueProcessCard], not a retelling:
/// one description of the process for the whole app, or the two drift apart.
class FairPlayPage extends StatelessWidget {
  const FairPlayPage({super.key});

  /// The column cap. One narrow column, like the lockout page — this is read,
  /// not scanned.
  static const double _maxWidth = 760;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.fairPlayPage;

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            PageContent(
              top: 28,
              maxWidth: _maxWidth,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  _Masthead(title: t.title, lede: t.lede),
                  const SizedBox(height: 24),
                  // The explainer first: four minutes that say what the cards
                  // below spell out (EG-887).
                  const FairPlayVideoPoster(),
                  const SizedBox(height: 24),
                  _ProseCard(title: t.why.title, paragraphs: [t.why.body]),
                  const SizedBox(height: 18),
                  const _ServerCard(),
                  const SizedBox(height: 18),
                  _ProseCard(title: t.free.title, paragraphs: [t.free.body]),
                  const SizedBox(height: 18),
                  const _PaidCard(),
                  const SizedBox(height: 18),
                  _ProseCard(
                    title: t.use.title,
                    paragraphs: [t.use.signals, t.use.people],
                  ),
                  const SizedBox(height: 18),
                  _ProseCard(
                    title: t.payouts.title,
                    paragraphs: [t.payouts.body],
                  ),
                  const SizedBox(height: 18),
                  _ProseCard(title: t.keep.title, paragraphs: [t.keep.body]),
                  const SizedBox(height: 18),
                  const _ChoiceCard(),
                  const SizedBox(height: 28),
                  _ScopeHeading(heading: t.chess.heading, note: t.chess.note),
                  const SizedBox(height: 14),
                  DueProcessCard(
                    action: OutlinedButton(
                      onPressed: () =>
                          const MyProfileTabRoute('tribunal').go(context),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Palette.lineStrong),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        t.tribunal.cta,
                        style: AppText.captionStrong.copyWith(
                          color: Palette.yellow,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _RefundCard(),
                ],
              ),
            ),
            // Full-bleed below the column, as on every reading page (EG-839).
            const SiteFooter(),
          ],
        ),
      ),
    );
  }
}

/// The page's head: the banner's shield, grown up, over the title and a lede.
/// The lockout page opens the same way with a red lock; this is its green
/// counterpart — the same conversation from the other side.
class _Masthead extends StatelessWidget {
  const _Masthead({required this.title, required this.lede});

  final String title;
  final String lede;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 74,
          height: 74,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Palette.greenFill16,
            shape: .circle,
            border: Border.all(color: Palette.greenBorder),
          ),
          child: const Icon(
            Icons.verified_user_outlined,
            size: 32,
            color: Palette.green,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 34),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Text(
            lede,
            textAlign: .center,
            style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.6),
          ),
        ),
      ],
    );
  }
}

/// The three things the server does on a puzzle session — the banner's claims,
/// one per line, with room to say what each one means.
class _ServerCard extends StatelessWidget {
  const _ServerCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.fairPlayPage.server;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _PointRow(icon: Icons.dns_outlined, text: t.moves),
          _PointRow(icon: Icons.visibility_off_outlined, text: t.solution),
          _PointRow(icon: Icons.timer_outlined, text: t.checks, isLast: true),
        ],
      ),
    );
  }
}

/// What a paid move carries under consent version 1 (EG-821, EG-825): one
/// line per signal, and the line that says what is never taken.
class _PaidCard extends StatelessWidget {
  const _PaidCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.fairPlayPage.paid;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(t.lede, style: _proseStyle),
          const SizedBox(height: 14),
          _PointRow(icon: Icons.tab_unselected_outlined, text: t.focus),
          _PointRow(icon: Icons.touch_app_outlined, text: t.pointer),
          _PointRow(icon: Icons.smart_toy_outlined, text: t.automation),
          _PointRow(icon: Icons.query_stats_outlined, text: t.timing),
          _PointRow(icon: Icons.block_outlined, text: t.never, isLast: true),
        ],
      ),
    );
  }
}

/// What the player agrees to, and where they take it back.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.fairPlayPage.choice;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(t.paidOnly, style: _proseStyle),
          const SizedBox(height: 10),
          Text(t.withdraw, style: _proseStyle),
          const SizedBox(height: 10),
          Text(t.rules, style: _proseStyle),
          const SizedBox(height: 14),
          Align(
            alignment: .centerLeft,
            child: PfCardLink(
              label: t.cta,
              onTap: () => const SettingsSectionRoute('privacy').go(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled card of plain paragraphs.
class _ProseCard extends StatelessWidget {
  const _ProseCard({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    return PfCard(
      title: title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          for (final (index, paragraph) in paragraphs.indexed)
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
              child: Text(paragraph, style: _proseStyle),
            ),
        ],
      ),
    );
  }
}

/// The body copy every card on the page is set in.
final TextStyle _proseStyle = AppText.caption.copyWith(
  fontSize: 13,
  height: 1.45,
);

/// The line between the puzzle card and the chess cards: a section title and
/// one sentence saying which of the two the reader's stake falls under.
class _ScopeHeading extends StatelessWidget {
  const _ScopeHeading({required this.heading, required this.note});

  final String heading;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(heading, style: AppText.h3),
        const SizedBox(height: 6),
        Text(note, style: AppText.caption.copyWith(fontSize: 13, height: 1.45)),
      ],
    );
  }
}

/// What a confirmed case pays back, and when. Two paragraphs on purpose: the
/// second is the one that keeps the first from reading as "instantly".
class _RefundCard extends StatelessWidget {
  const _RefundCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.fairPlayPage.refund;

    final style = AppText.caption.copyWith(fontSize: 13, height: 1.45);

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(t.body, style: style),
          const SizedBox(height: 10),
          Text(t.later, style: style),
        ],
      ),
    );
  }
}

/// One claim: a green glyph in the due-process card's badge, beside the text.
/// The same shape as that card's numbered steps, so the two cards read as a set.
class _PointRow extends StatelessWidget {
  const _PointRow({
    required this.icon,
    required this.text,
    this.isLast = false,
  });

  final IconData icon;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Palette.greenFill16,
              shape: .circle,
            ),
            child: Icon(icon, size: 13, color: Palette.green),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              text,
              style: AppText.caption.copyWith(fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
