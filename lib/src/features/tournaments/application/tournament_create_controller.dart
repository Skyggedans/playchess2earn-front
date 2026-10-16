import 'package:flutter_riverpod/flutter_riverpod.dart'
    show Notifier, NotifierProvider;
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournament_create_controller.g.dart';

/// The create wizard's five steps, plus the confirmation that follows.
enum TournamentWizardStep { format, prizes, sponsorship, rules, review, done }

/// A step another feature asks the open wizard to show, or null.
///
/// The wizard's step is its own dialog's state, so a rail drawn behind the
/// modal asks through this instead of reaching in. The dialog answers by
/// moving there and clearing the request; nothing is shown twice.
final tournamentWizardRequestProvider =
    NotifierProvider<TournamentWizardRequest, TournamentWizardStep?>(
      TournamentWizardRequest.new,
    );

class TournamentWizardRequest extends Notifier<TournamentWizardStep?> {
  @override
  TournamentWizardStep? build() => null;

  void ask(TournamentWizardStep step) => state = step;

  void clear() => state = null;
}

/// The wizard's draft, held across its steps.
///
/// A plain notifier over the domain's [TournamentDraft] rather than one hook
/// per field: the review step has to read every earlier answer at once, and the
/// deposit figure is derived from three of them.
@riverpod
class TournamentCreateController extends _$TournamentCreateController {
  @override
  TournamentDraft build() => TournamentDraft(
    name: '',
    // An hour out by default: far enough that the lobby can show it and people
    // can register, near enough to feel like tonight.
    startsAt: DateTime.now().add(const Duration(hours: 1)),
  );

  void setName(String name) => state = state.copyWith(name: name);

  void setVisibility(TournamentVisibility visibility) =>
      state = state.copyWith(visibility: visibility);

  void setVariant(GameVariant variant) =>
      state = state.copyWith(variant: variant);

  void setTimeControl({
    required int baseMs,
    required int incrementMs,
    GameTimeLimit? timeLimit,
  }) => state = state.copyWith(
    timeBaseMs: baseMs,
    timeIncrementMs: incrementMs,
    timeLimit: timeLimit ?? state.timeLimit,
  );

  /// Switches between a clock and no clock. The base and increment are kept, so
  /// coming back from unlimited restores what was set rather than a default.
  void setTimeLimit(GameTimeLimit limit) =>
      state = state.copyWith(timeLimit: limit);

  void setStartsAt(DateTime at) => state = state.copyWith(startsAt: at);

  void setDuration(int minutes) =>
      state = state.copyWith(durationMins: minutes.clamp(10, 480));

  void setMaxPlayers(int players) =>
      state = state.copyWith(maxPlayers: players.clamp(2, 1000));

  void setLateJoinMins(int? minutes) =>
      state = state.copyWith(lateJoinMins: minutes);

  void setMinGamesPlayed(int games) =>
      state = state.copyWith(minGamesPlayed: games.clamp(0, 10000));

  void setMinReputation(int reputation) =>
      state = state.copyWith(minReputation: reputation.clamp(0, 100));

  void setRatingRange({int? min, int? max}) =>
      state = state.copyWith(ratingMin: min, ratingMax: max);

  void setClubOnly({required bool isClubOnly}) =>
      state = state.copyWith(isClubOnly: isClubOnly);

  void setVoice({required bool allowsVoice}) =>
      state = state.copyWith(allowsVoice: allowsVoice);

  void setRecordingMode(TournamentRecordingMode mode) =>
      state = state.copyWith(recordingMode: mode);

  /// Switching model clears the other model's numbers, so a draft can never
  /// carry both an entry fee and a prize fund into the review step and leave
  /// the organizer guessing which one they are about to pay.
  void setPrizeModel(TournamentPrizeModel model) => state = state.copyWith(
    prizeModel: model,
    entryFee: model == .paidEntry ? state.entryFee : 0,
    prizeFund: model == .funded ? state.prizeFund : const <double>[],
  );

  void setEntryFee(double fee) =>
      state = state.copyWith(entryFee: fee < 0 ? 0 : fee);

  void setPrizeFundPlace(int index, double amount) {
    final fund = List<double>.from(state.prizeFund);

    while (fund.length <= index) {
      fund.add(0);
    }

    fund[index] = amount < 0 ? 0 : amount;

    state = state.copyWith(prizeFund: fund);
  }

  /// Attaches a registered brand, and locks the kit to that brand's.
  ///
  /// Four single-purpose methods replace the one that took four optional
  /// nullables, and the split is not cosmetic. Freezed's `copyWith` treats an
  /// explicit null as a clear, so `setSponsor(amount: x)` silently wiped the
  /// name, the logo and the accent — every caller that only meant to change
  /// the money. No method taking several optional nullables can be safe here.
  void selectSponsorBrand({
    required int sponsorId,
    required String name,
    String? logoUrl,
    String? accent,
  }) => state = state.copyWith(
    sponsorId: sponsorId,
    sponsorName: name,
    sponsorLogoUrl: logoUrl,
    sponsorAccent: accent,
  );

  void setSponsorAmount(double amount) =>
      state = state.copyWith(sponsorAmount: amount < 0 ? 0 : amount);

  /// The accent the event will wear, as `#rrggbb`.
  ///
  /// For a credited name this is the whole story — the server paints what the
  /// draft says, there being no brand kit to overrule it. For a registered
  /// brand it only keeps the wizard's preview honest: the kit is the truth,
  /// and the caller has already written the pick there.
  void setSponsorAccent(String? hex) =>
      state = state.copyWith(sponsorAccent: hex);

  /// The kit's logo, once the organizer gave the brand one from the wizard.
  /// As with the accent, the kit is the truth for a registered brand; this
  /// keeps the preview honest until the brand list catches up.
  void setSponsorLogoUrl(String? url) =>
      state = state.copyWith(sponsorLogoUrl: url);

  /// Books the event against one of the brand's campaigns, or none.
  ///
  /// Separate from [selectSponsorBrand] because the two are chosen at different
  /// moments — the brand before the wizard opens, the campaign on the same
  /// screen but after the budget is known — and folding them into one call
  /// would make picking a brand clear the campaign.
  void setSponsorCampaign(int? campaignId) =>
      state = state.copyWith(campaignId: campaignId);

  /// A thank-you rather than a payer: a brand with no account here.
  ///
  /// The amount is forced to zero because prize money needs somebody to
  /// charge, and a free-text string is not somebody. This is also the
  /// backward-compatible path for every organizer who used the old free-text
  /// field.
  void setSponsorCredit(String name) => state = state.copyWith(
    sponsorId: null,
    sponsorName: name,
    sponsorLogoUrl: null,
    sponsorAccent: null,
    sponsorAmount: 0,
    campaignId: null,
  );

  /// The credited name as it is typed.
  ///
  /// [setSponsorCredit] minus the accent clear. The name field fires this per
  /// keystroke, and an accent picked for the credit must survive the next
  /// letter — so it assumes credit mode was already entered through
  /// `setSponsorCredit('')`, which is where the brand's kit was dropped. The
  /// rest is cleared again all the same, because a keystroke arriving with a
  /// brand id still attached would name a payer the organizer never picked.
  void setSponsorCreditName(String name) => state = state.copyWith(
    sponsorId: null,
    sponsorName: name,
    sponsorLogoUrl: null,
    sponsorAmount: 0,
    campaignId: null,
  );

  /// Drops the sponsor wholesale rather than leaving a name with no money or
  /// money with no name — a half-filled sponsorship would escrow real funds.
  ///
  /// A `copyWith` with explicit nulls, not a field-by-field rebuild: the
  /// rebuild silently dropped any field added to [TournamentDraft] afterwards,
  /// so clearing the sponsor also reset whatever the wizard had grown since.
  void clearSponsor() => state = state.copyWith(
    sponsorId: null,
    sponsorName: null,
    sponsorLogoUrl: null,
    sponsorAccent: null,
    sponsorAmount: 0,
    campaignId: null,
  );

  /// Whether the draft is complete enough to leave [step].
  bool canLeave(TournamentWizardStep step) => switch (step) {
    .format => state.name.trim().length >= 3,
    .prizes => switch (state.prizeModel) {
      .paidEntry => state.entryFee > 0,
      .funded => state.prizeFund.any((amount) => amount > 0),
      .free || .unknown => true,
    },
    // No sponsor is fine. A brand needs a name and a non-negative amount; a
    // credit-only sponsor needs only a name, and its amount is already zero.
    .sponsorship =>
      state.sponsorName == null ||
          (state.sponsorName!.trim().isNotEmpty && state.sponsorAmount >= 0),
    .rules => state.durationMins >= 10 && state.maxPlayers >= 2,
    .review || .done => true,
  };
}
