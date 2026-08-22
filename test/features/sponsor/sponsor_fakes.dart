import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Records what was asked for, and answers with whatever the test set up.
///
/// The repository is the only boundary a widget test stubs: the real use cases,
/// the real providers and the real page all still run, so a test failing here
/// means the screen is wrong rather than the mock being wrong.
class FakeSponsorRepository implements SponsorRepository {
  final List<String> pageCalls = [];

  SponsorProfile? nextPage;
  List<SponsorListing> nextDirectory = const [];
  List<SponsorPackage> nextPackages = const [];

  /// Thrown by every call until it is cleared.
  ///
  /// Persistent, not one-shot, unlike `FakeResponsibleRepository.failNext`:
  /// Riverpod retries a provider that threw, so a fake that fails once and
  /// then succeeds leaves the widget in `AsyncData` and the error state
  /// untestable. The other fake gets away with one-shot because it stubs
  /// writes fired from a controller, which nothing retries.
  Object? failWith;

  @override
  Future<SponsorProfile> page(String slug) async {
    pageCalls.add(slug);

    _maybeFail();

    return nextPage ?? sponsorProfileFixture();
  }

  @override
  Future<List<SponsorListing>> directory({int page = 0}) async {
    _maybeFail();

    return nextDirectory;
  }

  @override
  Future<List<SponsorPackage>> packages() async {
    _maybeFail();

    return nextPackages;
  }

  void _maybeFail() {
    final failure = failWith;

    if (failure != null) throw failure;
  }
}

/// A verified brand with one past event — the shape the page is drawn against.
SponsorProfile sponsorProfileFixture({
  List<SponsorEvent> live = const [],
  List<SponsorEvent> upcoming = const [],
  List<SponsorEvent>? past,
  SponsorPerk? perk = const SponsorPerk(
    code: 'NW-CHESS15',
    description: '15% off Nordwing flights.',
  ),
  SponsorPerson? person = const SponsorPerson(
    nickname: 'm.lindqvist',
    role: 'OWNER',
  ),
  SponsorStats stats = const SponsorStats(
    addedToPrizePools: 24500,
    tournamentsSponsored: 12,
    playersReached: 8420,
    biggestPrizePool: 5000,
  ),
}) => SponsorProfile(
  slug: 'nordwing',
  name: 'NORDWING',
  about: 'Scandinavian airline backing competitive rapid chess across Europe.',
  accent: '#c9d645',
  isVerified: true,
  categoryLabel: 'Aviation · travel',
  sponsorSince: DateTime.utc(2024, 3, 12),
  company: const SponsorCompany(
    legalName: 'Nordwing Aviation AB',
    industry: 'Aviation · travel',
    headquarters: 'Stockholm, Sweden',
    website: 'https://nordwing.example.com',
    isVerified: true,
  ),
  perk: perk,
  stats: stats,
  live: live,
  upcoming: upcoming,
  past: past ?? [sponsorEventFixture()],
  totalTournaments: live.length + upcoming.length + (past?.length ?? 1),
  person: person,
);

SponsorEvent sponsorEventFixture({
  String id = 'tourney000001',
  String name = 'Nordwing Weekly Arena #11',
  int players = 743,
  double pool = 1500,
  String? winnerNickname = 'dr_caro_kann',
}) => SponsorEvent(
  id: id,
  name: name,
  slug: 'nwa11',
  speed: .blitz,
  timeBaseMs: 180000,
  timeIncrementMs: 0,
  startsAt: DateTime.utc(2026, 5, 31, 18),
  players: players,
  pool: pool,
  sponsorBoost: 500,
  winnerNickname: winnerNickname,
);
