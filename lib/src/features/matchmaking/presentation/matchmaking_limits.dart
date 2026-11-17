/// How long an automatic search may look before it is called off on the
/// server and the page says nobody was found (EG-764).
///
/// The client's own: the server keeps an unmatched seek for ten minutes, a
/// ceiling for a client that went away, not a wait anybody should sit through.
/// A minute without an opponent says the pool at these terms is empty, and the
/// lobby is the better way to a game.
const matchmakingSearchLimit = Duration(seconds: 60);

/// How long the page may wait for matchmaking's first answer — the state the
/// server holds, or a search it has just started — before it says it is not
/// answering and offers Try again and Leave instead of a spinner (EG-764).
const matchmakingConnectLimit = Duration(seconds: 15);
