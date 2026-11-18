import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/maintenance/application/maintenance_provider.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/maintenance/presentation/widgets/maintenance_games_card.dart';
import 'package:playchess2earn/src/features/maintenance/presentation/widgets/maintenance_money_note.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// The maintenance wall (design `#maintenance`), shown instead of the app while
/// the platform is down.
///
/// Full-bleed with its own brand mark, unlike [NotFoundPage] which keeps the app
/// chrome — a 404 is a wrong turn inside a working product, this is the product
/// being gone, and the two must not look like the same severity.
///
/// The brand mark here is deliberately NOT [MainLogo]: that one navigates home
/// on tap, and offering a way "back into the app" from the screen that exists
/// because there is no app to go back into is a promise it cannot keep.
class MaintenancePage extends ConsumerWidget {
  const MaintenancePage({super.key, required this.kind, this.status});

  /// Which of the two walls this is. [MaintenanceKind.none] never reaches here.
  final MaintenanceKind kind;

  /// What the server managed to say. Always null when [kind] is
  /// [MaintenanceKind.unreachable] — a platform we cannot reach told us nothing.
  final MaintenanceStatus? status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.maintenance;
    final isScheduled = kind == .scheduled;
    final note = status?.note;

    return Scaffold(
      backgroundColor: Palette.navy1,
      body: Container(
        decoration: const BoxDecoration(
          // The mockup's radial wash from the top edge, as on the geo wall.
          gradient: RadialGradient(
            center: Alignment(0, -1.1),
            radius: 1.15,
            colors: [Color(0x1AE3B172), Color(0x00E3B172)],
            stops: [0, 0.65],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    const _Brand(),
                    const SizedBox(height: 30),
                    Text(
                      (isScheduled ? t.scheduled.tag : t.unreachable.tag)
                          .toUpperCase(),
                      textAlign: .center,
                      style: AppText.label.copyWith(
                        fontSize: 11,
                        letterSpacing: 1.6,
                        color: Palette.yellow,
                      ),
                    ),
                    const SizedBox(height: 12),
                    isScheduled
                        ? _ScheduledHeading(status: status)
                        : Text(
                            t.unreachable.title,
                            textAlign: .center,
                            style: AppText.display.copyWith(
                              fontSize: 34,
                              height: 1.2,
                            ),
                          ),
                    if (!isScheduled) ...[
                      const SizedBox(height: 12),
                      Text(
                        t.unreachable.body,
                        textAlign: .center,
                        style: AppText.bodyDim.copyWith(
                          fontSize: 14.5,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 16),
                      GhostButton(
                        onPressed: () =>
                            ref.invalidate(maintenanceStatusProvider),
                        child: Text(t.unreachable.retry),
                      ),
                    ],
                    if (note != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        note,
                        textAlign: .center,
                        style: AppText.bodyDim.copyWith(
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    const MaintenanceMoneyNote(),
                    const SizedBox(height: 16),
                    MaintenanceGamesCard(pausedGame: status?.pausedGame),
                    const SizedBox(height: 20),
                    const _Footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The centred wordmark (design `.maint-brand`). Static — see the page doc.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final title = context.t.common.appTitle;
    final accentIndex = title.indexOf('2');

    return Row(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      crossAxisAlignment: .center,
      children: [
        const BrandMark(size: 24),
        const SizedBox(width: 10),
        Text.rich(
          accentIndex < 0
              ? TextSpan(text: title)
              : TextSpan(
                  children: [
                    TextSpan(text: title.substring(0, accentIndex)),
                    TextSpan(
                      text: '2',
                      style: AppText.bodyBold.copyWith(
                        fontSize: 16,
                        color: Palette.yellow,
                      ),
                    ),
                    TextSpan(text: title.substring(accentIndex + 1)),
                  ],
                ),
          style: AppText.bodyBold.copyWith(fontSize: 16),
        ),
      ],
    );
  }
}

/// "Back at 06:30" plus the muted "— about 25 min".
///
/// The time is the viewer's own, not UTC: a wall that prints a timezone the
/// reader has to convert is a wall that has not actually answered "when".
class _ScheduledHeading extends StatelessWidget {
  const _ScheduledHeading({required this.status});

  final MaintenanceStatus? status;

  @override
  Widget build(BuildContext context) {
    final t = context.t.maintenance.scheduled;
    final backAt = status?.backAt;
    final eta = status?.etaMinutes;

    final head = backAt == null
        ? t.backSoon
        : t.backAt(
            time:
                '${backAt.hour.toString().padLeft(2, '0')}:'
                '${backAt.minute.toString().padLeft(2, '0')}',
          );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: head),
          // Zero is not "no estimate" — it is work that has run past its own
          // estimate, and saying "about 0 min" would be worse than saying
          // nothing.
          if (eta != null)
            TextSpan(
              text: eta == 0 ? t.etaImminent : t.eta(minutes: eta),
              style: AppText.bodyDim.copyWith(fontSize: 20, height: 1.2),
            ),
        ],
      ),
      textAlign: .center,
      style: AppText.display.copyWith(fontSize: 34, height: 1.2),
    );
  }
}

/// Where to go when the app cannot tell you anything else (design `.maint-foot`).
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final t = context.t.maintenance.footer;

    // The mockup also points at a status host. It is not linked here because
    // nothing in this product serves one, and the single link on the screen that
    // exists for when nothing else works must not be the one that goes nowhere.
    return Wrap(
      alignment: .center,
      crossAxisAlignment: .center,
      children: [
        Text(
          '${t.updates} ',
          style: AppText.captionFaint.copyWith(fontSize: 12),
        ),
        _FooterLink(
          label: supportEmail,
          uri: Uri(scheme: 'mailto', path: supportEmail),
        ),
      ],
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.uri});

  final String label;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => launchUrl(uri, mode: .externalApplication),
        child: Text(
          label,
          style: AppText.captionFaint.copyWith(
            fontSize: 12,
            color: Palette.yellow,
            decoration: .underline,
            decorationColor: Palette.yellow,
          ),
        ),
      ),
    );
  }
}
