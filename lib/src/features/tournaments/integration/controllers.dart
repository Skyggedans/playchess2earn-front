// The create wizard's draft, exposed so another feature can preset it.
// Consumer: the brand launch flow, which attaches the brand before the wizard
// opens rather than asking the organizer to pick it again.
export 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart'
    show tournamentCreateControllerProvider;

// The "remind me" toggle, exposed for cross-feature composition.
// Consumer: the Watch hub's quiet-hours schedule, whose readers are deciding
// whether to turn up rather than whether to enter.
export 'package:playchess2earn/src/features/tournaments/application/tournament_reminder_controller.dart'
    show tournamentReminderControllerProvider;
