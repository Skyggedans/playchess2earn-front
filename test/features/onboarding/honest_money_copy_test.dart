import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/money_example.dart';

/// What the product says about money has to be what the server does (EG-721).
///
/// A win is credited to the balance as the game ends; a withdrawal is reviewed
/// and confirmed by e-mail before it is sent, so nothing about it is instant.
/// The settlement rake is 5% of the winnings — the loser's stake — so two
/// stakes of $10 pay the winner $19.50, not the $19 the wizard printed.
void main() {
  final onboarding = t.onboarding;

  test('onboarding promises no instant withdrawal', () {
    final copy = [
      onboarding.money.pointWithdraw,
      onboarding.money.payoutSub,
      onboarding.start.depositDesc,
    ].join(' ').toLowerCase();

    expect(copy, isNot(contains('instant')));
    expect(copy, isNot(contains('withdraw any time')));
  });

  test('onboarding says a withdrawal needs the one-time ID check '
      '(EG-845)', () {
    expect(
      t.onboarding.money.pointWithdraw,
      contains('Withdrawals require a one-time ID check.'),
    );
  });

  test("onboarding's worked example pays what the server pays", () {
    final example = MoneyExample.from(rakeBps: defaultSettlementRakeBps);

    expect(example.payoutCents, 1950);
    expect(example.feeCents, 50);
    expect(
      onboarding.money.payoutFee(fee: r'$0.50', percent: '5'),
      r'− $0.50 platform fee (5% of the winnings)',
    );
  });

  test('the rake line of a result says what the percentage is of', () {
    final line = t.game.payout.rakePercent(percent: '5');

    expect(line, contains('5% of the winnings'));
  });

  test('one waiting game is not "1 games"', () {
    final board = t.lobby.board;

    expect(board.gamesWaiting(count: 1), '1 game waiting for you');
    expect(board.gamesWaiting(count: 2), '2 games waiting for you');
  });
}
