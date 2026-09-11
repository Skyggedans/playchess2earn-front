import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/due_process_card.dart';

/// What fair play actually is here, told in three cards: what the server does
/// on every puzzle session, how a case is decided, and what a confirmed case
/// pays back.
///
/// The puzzle hub's banner says "How it works" and this is where it leads. The
/// copy is held to what the system does — every claim on this page has a
/// service behind it — and it deliberately stops short of the mockup's "caught
/// cheating = instant full refund": a refund follows a verdict, and a verdict
/// takes as long as a panel takes.
///
/// The first card is the puzzle server's: moves validated, solution withheld,
/// time on the server clock — and nothing more, because that is all it does. A
/// puzzle session opens no case. Cases, panels and refunds are the chess game's
/// machinery, so the two cards that describe them sit under a heading that says
/// so rather than letting a puzzle player read a chess promise as their own.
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
        child: PageContent(
          top: 28,
          maxWidth: _maxWidth,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              _Masthead(title: t.title, lede: t.lede),
              const SizedBox(height: 24),
              const _ServerCard(),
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
