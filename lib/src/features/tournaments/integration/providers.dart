// The public schedule, exposed for cross-feature composition.
// Consumer: the Watch hub's quiet-hours panel, which lists what is on next when
// there are barely any live boards to watch.
export 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart'
    show tournamentScheduleProvider;
export 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart'
    show TournamentCard, TournamentPage, TournamentScheduleFilter;
// The tournament on screen, exposed so another feature can read whether the
// viewer has joined it and whether late entry is still open.
// Consumer: sponsor (the featured live event on a brand's page, which offers
// Join now only to a viewer who could actually enter).
export 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart'
    show tournamentProvider;
