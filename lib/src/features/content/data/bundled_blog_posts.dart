import 'package:playchess2earn/src/features/content/domain/blog_post.dart';

/// Every post the blog carries, newest first.
///
/// Bundled rather than fetched: there is no CMS, and a post that ships with
/// the app cannot fail to load. The history post is told from the client's
/// own commit log — every date and milestone in it is one a commit records.
///
/// The back's `SeoService.BLOG_POSTS` mirrors each post's slug, title, summary
/// and date for the head a crawler reads (EG-833): a new post goes there too,
/// or it is served noindex.
const bundledBlogPosts = <BlogPost>[
  BlogPost(
    slug: 'how-playinchess-was-built',
    publishedOn: '2026-11-19',
    title: 'How PlayInChess was built',
    summary:
        'From a sign-in sketch in November 2023 to live games, a wallet, '
        'tournaments, puzzles, sponsorship and fair play — the story of the '
        'platform, phase by phase, as its commit history tells it.',
    sections: [
      BlogSection(
        heading: 'The start',
        paragraphs: [
          'The first commit of the PlayInChess client landed on 10 November '
              '2023. The week after it brought the first sketches of a sign-in '
              'screen and a sign-in dialog, and by December the app had a '
              '"play a random game" card, its first support for money and the '
              'logic for choosing a game\'s time.',
          'December 2023 laid the plumbing the platform still runs on: a '
              'typed REST client, a STOMP client for the live socket, generated '
              'app configuration, logging, a router, a Docker build and a clean '
              'setup script. The year ended with a working sign-in and sign-out '
              'flow, Google sign-in and authenticated socket channels.',
        ],
      ),
      BlogSection(
        heading: 'The lobby',
        paragraphs: [
          'January 2024 was the lobby: games waiting for an opponent, with '
              'pagination and sorting, a new main menu and tokens that refresh '
              'themselves for the sockets as well as for requests.',
        ],
      ),
      BlogSection(
        heading: 'The game core',
        paragraphs: [
          'From the end of January to March 2024 the game itself took shape: '
              'the board, the move history and navigating through it, game '
              'controls, scoring, a game that survives a page refresh, aborting, '
              'taking a move back, rematches and the clocks. Notifications '
              'followed in March, and over the summer of 2024 the first pieces '
              'of chat, the choice of game variant and a waiting-for-opponent '
              'state.',
        ],
      ),
      BlogSection(
        heading: 'A new foundation',
        paragraphs: [
          'Work resumed in May 2026 with a rebuild of the foundations. The '
              'code was reorganised into feature slices along Clean '
              'Architecture lines — data sources, repositories, use cases and '
              'presentation — with every cross-feature dependency routed through '
              'a published integration layer. The dartchess library joined as a '
              'submodule, and live video recording of games '
              'arrived through LiveKit, together with an evaluation bar.',
          'June 2026 brought the redesign: a responsive layout foundation, '
              'localisation with per-feature bundles, a shared UI kit, a new home '
              'page and header, and a game page rebuilt block by block — the info '
              'bar, the video panel, the move list, in-game and spectator chat, '
              'a live spectators panel and post-game analysis with selectable '
              'rounds. Player profiles, friends and a not-found page arrived the '
              'same month.',
        ],
      ),
      BlogSection(
        heading: 'Players, reputation and the wallet',
        paragraphs: [
          'July 2026 filled in the social side — challenges, a players '
              'leaderboard, following, board and piece themes in settings, '
              'premoves and push notifications — and with it e-mail '
              'verification, search-engine metadata, a reputation score and a '
              'referral programme.',
          'On 21 July 2026 the wallet arrived: balances and history wired to '
              'the wallet backend. August added the deposit flow from amount to '
              'credited, transactions and their confirmations in the history, '
              'standing auto-withdrawals, a jurisdiction wall that refuses money '
              'rather than the whole product, and an identity check that stands '
              'between a session and larger withdrawals.',
        ],
      ),
      BlogSection(
        heading: 'Puzzles and tournaments',
        paragraphs: [
          'Puzzles landed on 1 August 2026 — a hub, a free solving board, '
              'Rush Bet with a stake and a cash-out, and head-to-head duels, '
              'races and puzzle tournaments with matching and live standings.',
          'Arena tournaments followed on 3 August: a tournament lobby, a '
              'create wizard and the live arena with its pairing banner, your '
              'own position and running standings, the boards in play and the '
              'prize pool filling up. A matchmaker that finds an opponent for '
              'you arrived the same month.',
        ],
      ),
      BlogSection(
        heading: 'Fair play',
        paragraphs: [
          'Fair play has been part of the platform since July 2026, when the '
              'Tribunal arrived: cases, blind voting and a verdict archive, '
              'alongside an account lock for a confirmed case. In August every '
              'staked game became a recorded one, and a locked player gained an '
              'appeal they can actually file, with a refund their opponent can '
              'see. In October an upheld appeal began to list everything it put '
              'right.',
        ],
      ),
      BlogSection(
        heading: 'Sponsorship',
        paragraphs: [
          'Sponsorship opened in late August 2026 with a public page for each '
              'brand and a pitch for becoming one, then a brand card beside the '
              'arena chat and a screen for each campaign. October gave brands '
              'their own teams and platform administrators a review queue, and '
              'in November the winner badge became a live placement.',
        ],
      ),
      BlogSection(
        heading: 'Rules, tests and the move to GitLab',
        paragraphs: [
          'September 2026 wrote the game rules down as a contract shared with '
              'the server and checked by tests on both sides, added end-to-end '
              'tests that drive the real app in a browser, and gave crazyhouse '
              'its hands and drops. At the end of October the lobby became the '
              'front door for guests and members alike, and the repository was '
              'set up for a second developer.',
          'On 2 November 2026 continuous integration moved from GitHub '
              'Actions to GitLab CI on a self-hosted runner, and the repositories '
              'moved to GitLab with it. A week later a green push to the main '
              'branch began deploying itself to the test stand.',
        ],
      ),
      BlogSection(
        heading: 'Where it stands',
        paragraphs: [
          'More than twelve hundred commits after the first one, the client '
              'plays nine chess variants live and for a stake, runs arenas and '
              'puzzle races, holds money in a wallet, lets brands sponsor events '
              'and keeps a fair-play process behind it all. This blog is where '
              'what comes next will be written up.',
        ],
      ),
    ],
  ),
];
