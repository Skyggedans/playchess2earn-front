import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

/// The toast used to say only "waiting for an opponent", which leaves out the
/// one number that predicts how long that will be. The server already returns
/// the row's rank; the copy just never used it.
void main() {
  final cg = t.home.cg;

  test('the confirmation names where the game landed', () {
    expect(cg.createdAt(pos: 5), contains('#5'));
  });

  test('and the fallback still says what happened', () {
    // A backend that sent no position gets the plain sentence rather than a
    // guessed place.
    expect(cg.created, isNotEmpty);
    expect(cg.created, isNot(contains('#')));
  });
}
