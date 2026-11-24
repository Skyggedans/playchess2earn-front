import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/geo/application/geo_provider.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';
import 'package:playchess2earn/src/features/home/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The published jurisdiction list, reached from the auth pages' legal footnote
/// and from the wall's own "see the list" link.
///
/// Full-bleed and reachable from behind the wall — refusing someone service and
/// then hiding the reason would be worse than refusing them.
class EligibleJurisdictionsPage extends ConsumerWidget {
  const EligibleJurisdictionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.geo.jurisdictions;

    return Scaffold(
      backgroundColor: Palette.navy1,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 60),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        const Align(alignment: .centerLeft, child: MainLogo()),
                        const SizedBox(height: 34),
                        Text(
                          t.title,
                          style: AppText.display.copyWith(fontSize: 31),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          t.subtitle,
                          style: AppText.bodyDim.copyWith(
                            fontSize: 14.5,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 28),
                        ref
                            .watch(geoJurisdictionsProvider)
                            .when(
                              data: (data) => _Lists(jurisdictions: data),
                              loading: () => const Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 40),
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              error: (_, _) => Text(
                                t.cantLoad,
                                style: AppText.bodyDim.copyWith(fontSize: 14),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
              // Full-bleed below the column, as on every reading page
              // (EG-839).
              const SiteFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Lists extends StatelessWidget {
  const _Lists({required this.jurisdictions});

  final GeoJurisdictions jurisdictions;

  @override
  Widget build(BuildContext context) {
    final t = context.t.geo.jurisdictions;

    final sections = <Widget>[
      if (jurisdictions.openByDefault)
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Text(
            t.openByDefault,
            style: AppText.body.copyWith(fontSize: 14, height: 1.6),
          ),
        ),
      if (jurisdictions.allowed.isNotEmpty)
        _Section(
          title: t.allowedHeading,
          colour: Palette.green,
          countries: jurisdictions.allowed,
        ),
      if (jurisdictions.freePlayOnly.isNotEmpty)
        _Section(
          title: t.freeHeading,
          colour: Palette.yellow,
          countries: jurisdictions.freePlayOnly,
        ),
      if (jurisdictions.blocked.isNotEmpty)
        _Section(
          title: t.blockedHeading,
          colour: Palette.red,
          countries: jurisdictions.blocked,
        ),
    ];

    // An unrestricted deployment says so, rather than showing three empty
    // headings under a page titled "where we are available".
    if (sections.isEmpty) {
      return EmptyState.line(t.empty, padding: EdgeInsets.zero);
    }

    return Column(crossAxisAlignment: .stretch, children: sections);
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.colour,
    required this.countries,
  });

  final String title;
  final Color colour;
  final List<GeoCountry> countries;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: colour, shape: .circle),
              ),
              const SizedBox(width: 9),
              Text(title, style: AppText.bodyBold.copyWith(fontSize: 14.5)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final country in countries)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.navy2,
                    borderRadius: AppRadii.brSm,
                    border: Border.all(color: Palette.line),
                  ),
                  child: Text(
                    country.name,
                    style: AppText.caption.copyWith(fontSize: 12.5),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
