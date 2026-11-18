import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// Counts one impression of [brand]'s [placement] when [child] first builds,
/// and again only if the brand or the placement changes (EG-785).
///
/// First build rather than "on screen": the app carries no visibility
/// detector, and every placement wrapped here is at the top of its screen,
/// where a first build and being seen are the same moment. A rebuild reports
/// nothing, and the beacon drops a remount inside its repeat window.
///
/// Wrap only the real placement — never a preview of it on the brand's own
/// pages, which would count the brand looking at itself.
class SponsorImpression extends HookConsumerWidget {
  const SponsorImpression({
    super.key,
    required this.brand,
    required this.placement,
    required this.child,
  });

  /// The brand's slug.
  final String brand;
  final SponsorBeaconPlacement placement;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useEffect(() {
      ref.read(sponsorBeaconProvider).impression(brand, placement);

      return null;
    }, [brand, placement]);

    return child;
  }
}
