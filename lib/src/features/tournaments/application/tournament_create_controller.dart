import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournament_create_controller.g.dart';

/// The create wizard's five steps, plus the confirmation that follows.
enum TournamentWizardStep { format, prizes, sponsorship, rules, review, done }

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

  void setTimeControl({required int baseMs, required int incrementMs}) =>
      state = state.copyWith(timeBaseMs: baseMs, timeIncrementMs: incrementMs);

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

  void setSponsor({
    String? name,
    String? logoUrl,
    String? accent,
    double? amount,
  }) => state = state.copyWith(
    sponsorName: name,
    sponsorLogoUrl: logoUrl,
    sponsorAccent: accent,
    sponsorAmount: amount ?? state.sponsorAmount,
  );

  /// Drops the sponsor wholesale rather than leaving a name with no money or
  /// money with no name — a half-filled sponsorship would escrow real funds.
  void clearSponsor() => state = TournamentDraft(
    name: state.name,
    visibility: state.visibility,
    variant: state.variant,
    timeBaseMs: state.timeBaseMs,
    timeIncrementMs: state.timeIncrementMs,
    startsAt: state.startsAt,
    durationMins: state.durationMins,
    maxPlayers: state.maxPlayers,
    minPlayers: state.minPlayers,
    minGamesPlayed: state.minGamesPlayed,
    minReputation: state.minReputation,
    isClubOnly: state.isClubOnly,
    allowsVoice: state.allowsVoice,
    recordingMode: state.recordingMode,
    prizeModel: state.prizeModel,
    entryFee: state.entryFee,
    prizeFund: state.prizeFund,
    lateJoinMins: state.lateJoinMins,
    ratingMin: state.ratingMin,
    ratingMax: state.ratingMax,
  );

  /// Whether the draft is complete enough to leave [step].
  bool canLeave(TournamentWizardStep step) => switch (step) {
    .format => state.name.trim().length >= 3,
    .prizes => switch (state.prizeModel) {
      .paidEntry => state.entryFee > 0,
      .funded => state.prizeFund.any((amount) => amount > 0),
      .free || .unknown => true,
    },
    .sponsorship =>
      state.sponsorName == null ||
          (state.sponsorName!.trim().isNotEmpty && state.sponsorAmount >= 0),
    .rules => state.durationMins >= 10 && state.maxPlayers >= 2,
    .review || .done => true,
  };
}
