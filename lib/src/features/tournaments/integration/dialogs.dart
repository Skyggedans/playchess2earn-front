// The tournament create wizard, exposed for cross-feature composition.
// Consumers: the brand launch flow, which brackets the five wizard steps with a
// brand pre-flight and a live confirmation of its own; and user (the
// organizer's own profile header, whose Create tournament action opens the same
// wizard).
export 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart'
    show showTournamentCreateDialog;
