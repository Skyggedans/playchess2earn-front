// Public user widgets exposed for cross-feature composition (nickname/rating
// tags displayed in game, lobby, notifications, and running-games panels; the
// follow heart used on the players leaderboard), plus the reputation band's
// presentation metadata — the lobby renders the same colours and band names on
// its reputation column as the profile does. The sponsor's winner badge is the
// one the profile draws, so the sponsor pages preview that placement with it.
export 'package:playchess2earn/src/features/user/presentation/profile/reputation_band_ui.dart';
export 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart'
    show WinnerBadge;
export 'package:playchess2earn/src/features/user/presentation/widgets/follow_heart_button.dart';
export 'package:playchess2earn/src/features/user/presentation/widgets/reputation_pill.dart';
export 'package:playchess2earn/src/features/user/presentation/widgets/user_rating.dart';
export 'package:playchess2earn/src/features/user/presentation/widgets/user_tag.dart';
