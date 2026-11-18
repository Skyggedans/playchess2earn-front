import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

export 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart'
    show SponsorBeaconPlacement;

/// Public adapter: the viewer followed [brand]'s [placement] to the brand
/// (EG-785). Call it from the tap that leaves for the brand's page or site.
///
/// Takes a [BuildContext] rather than a `WidgetRef` so a plain
/// `StatelessWidget` placement can report without becoming a consumer. Fire
/// and forget: the beacon batches it, and a failed send is silent.
///
/// Consumers: the tournament header's brand band and sponsor card, the lobby's
/// brand band and Sponsored tag, and a champion's winner badge.
void reportSponsorClick(
  BuildContext context,
  String brand,
  SponsorBeaconPlacement placement,
) => ProviderScope.containerOf(
  context,
  listen: false,
).read(sponsorBeaconProvider).click(brand, placement);
