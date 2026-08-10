// The in-progress new-game draft, exposed for cross-feature composition.
// Consumer: matchmaking — the "Find an opponent" button hands off by
// navigating, and the pre-game screen reads the terms the player composed here
// rather than having them passed through the route.
export 'package:playchess2earn/src/features/create_game/application/providers.dart'
    show NewGameDraft, newGameDraftProvider;
