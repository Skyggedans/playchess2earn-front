import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// The sponsorship half of the create wizard's draft.
///
/// The bug these exist for: `setSponsor` took four optional nullables, and
/// Freezed's `copyWith` treats an explicit null as a clear — so changing only
/// the amount silently wiped the brand's name, logo and accent. It is four
/// single-purpose methods now, and nothing here can express the old call.
void main() {
  late ProviderContainer container;

  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  TournamentCreateController controller() =>
      container.read(tournamentCreateControllerProvider.notifier);

  TournamentDraft draft() => container.read(tournamentCreateControllerProvider);

  void selectNordwing() => controller().selectSponsorBrand(
    sponsorId: 42,
    name: 'NORDWING',
    logoUrl: 'https://cdn.example.com/nw.png',
    accent: '#c9d645',
  );

  test('changing the amount leaves the brand alone', () {
    selectNordwing();

    controller().setSponsorAmount(300);

    final result = draft();

    expect(result.sponsorId, 42);
    expect(result.sponsorName, 'NORDWING');
    expect(result.sponsorLogoUrl, 'https://cdn.example.com/nw.png');
    expect(result.sponsorAccent, '#c9d645');
    expect(result.sponsorAmount, 300);
  });

  test('the campaign travels with the brand and dies with it', () {
    selectNordwing();
    controller().setSponsorCampaign(7);

    expect(draft().campaignId, 7);
    expect(tournamentDraftToModel(draft()).campaignId, 7);

    // A campaign id with no brand names a plan nobody is being charged
    // against, so clearing the sponsor has to take it too.
    controller().clearSponsor();

    expect(draft().campaignId, isNull);
    expect(tournamentDraftToModel(draft()).campaignId, isNull);
  });

  test('crediting a brand drops the campaign along with the money', () {
    selectNordwing();
    controller().setSponsorCampaign(7);

    controller().setSponsorCredit('NORDWING');

    expect(draft().campaignId, isNull);
  });

  test('a negative contribution is floored rather than sent', () {
    selectNordwing();

    controller().setSponsorAmount(-50);

    expect(draft().sponsorAmount, 0);
  });

  test('crediting a brand drops the id and the money with it', () {
    selectNordwing();
    controller().setSponsorAmount(300);

    controller().setSponsorCredit('NORDWING');

    final result = draft();

    expect(result.sponsorName, 'NORDWING');
    expect(result.sponsorId, isNull);
    // Prize money needs somebody to charge, and a string is not somebody.
    expect(result.sponsorAmount, 0);
  });

  test(
    'clearing the sponsor keeps everything else the wizard has collected',
    () {
      // The old clearSponsor rebuilt the draft field by field, so it silently
      // dropped whatever had been added to TournamentDraft since it was written.
      controller().setName('Friday Night Blitz');
      controller().setMaxPlayers(64);
      selectNordwing();
      controller().setSponsorAmount(300);

      controller().clearSponsor();

      final result = draft();

      expect(result.sponsorName, isNull);
      expect(result.sponsorId, isNull);
      expect(result.sponsorAmount, 0);
      expect(result.name, 'Friday Night Blitz');
      expect(result.maxPlayers, 64);
    },
  );

  test('the organizer no longer fronts the brand contribution', () {
    controller().setPrizeModel(.funded);
    controller().setPrizeFundPlace(0, 500);
    controller().setPrizeFundPlace(1, 250);
    controller().setPrizeFundPlace(2, 100);
    selectNordwing();
    controller().setSponsorAmount(300);

    final result = draft();

    // 850 off the organizer, 300 off the brand — two holds, not one.
    expect(result.deposit, 850);
    expect(result.sponsorDeposit, 300);
  });

  test('a credited brand costs the organizer nothing extra', () {
    controller().setPrizeModel(.funded);
    controller().setPrizeFundPlace(0, 500);
    controller().setSponsorCredit('NORDWING');

    expect(draft().deposit, 500);
    expect(draft().sponsorDeposit, 0);
  });

  test('a credit-only sponsor never sends money over the wire', () {
    // The server refuses prize money without a registered brand, so sending an
    // amount would turn a thank-you into a 400.
    controller().setSponsorCredit('NORDWING');
    controller().setSponsorAmount(300);

    final model = tournamentDraftToModel(draft());

    expect(model.sponsorName, 'NORDWING');
    expect(model.sponsorId, isNull);
    expect(model.sponsorAmount, 0);
  });

  test('a registered brand sends its id and its money', () {
    selectNordwing();
    controller().setSponsorAmount(300);

    final model = tournamentDraftToModel(draft());

    expect(model.sponsorId, 42);
    expect(model.sponsorAmount, 300);
  });

  test('a picked accent survives the amount and goes with the sponsor', () {
    selectNordwing();

    controller().setSponsorAccent('#5b6cf0');
    controller().setSponsorAmount(300);

    expect(draft().sponsorAccent, '#5b6cf0');

    controller().clearSponsor();

    expect(draft().sponsorAccent, isNull);
  });

  test('typing a credited name keeps the accent picked for it', () {
    // The name field fires per keystroke, so a pick that vanished on the next
    // letter would be no pick at all.
    controller().setSponsorCredit('');
    controller().setSponsorAccent('#5b6cf0');

    controller().setSponsorCreditName('NORD');

    final result = draft();

    expect(result.sponsorName, 'NORD');
    expect(result.sponsorId, isNull);
    expect(result.sponsorAccent, '#5b6cf0');
  });

  test('naming a credit still drops everything a brand had but the accent', () {
    selectNordwing();
    controller().setSponsorAmount(300);
    controller().setSponsorCampaign(7);
    controller().setSponsorAccent('#5b6cf0');

    controller().setSponsorCreditName('NORDWING');

    final result = draft();

    expect(result.sponsorId, isNull);
    expect(result.sponsorLogoUrl, isNull);
    expect(result.sponsorAmount, 0);
    expect(result.campaignId, isNull);
    expect(result.sponsorAccent, '#5b6cf0');
  });

  test('switching to a credit still clears a picked accent', () {
    // Entering credit mode is a fresh start: the accent picked for a brand
    // must not travel to a name that has no kit.
    selectNordwing();
    controller().setSponsorAccent('#5b6cf0');

    controller().setSponsorCredit('X');

    expect(draft().sponsorAccent, isNull);
  });

  test('a credit-only sponsor sends its accent over the wire', () {
    // No brand kit to overrule it: the server paints what the draft says.
    controller().setSponsorCredit('');
    controller().setSponsorAccent('#5b6cf0');
    controller().setSponsorCreditName('NORDWING');

    final model = tournamentDraftToModel(draft());

    expect(model.sponsorId, isNull);
    expect(model.sponsorAccent, '#5b6cf0');
  });

  test('the sponsorship step can be left with no sponsor at all', () {
    expect(controller().canLeave(.sponsorship), isTrue);
  });

  test('the sponsorship step cannot be left with a nameless brand', () {
    controller().setSponsorCredit('   ');

    expect(controller().canLeave(.sponsorship), isFalse);
  });
}
