import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/onboarding/data/models/onboarding_models.dart';

void main() {
  test('completing onboarding sends no recording defaults', () {
    const request = OnboardingCompleteRequest(selfAssessedLevel: 'club');

    expect(request.toJson().keys.toSet(), {'selfAssessedLevel'});
  });
}
