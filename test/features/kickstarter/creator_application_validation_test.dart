import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/creator_application_validation.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

/// The creator program's sign-up form checks what the server checks
/// (EG-875), so a mistake is shown at the field and not as a refusal.
void main() {
  test('a name, a nickname and a language are required and bounded', () {
    expect(requiredText('', maxLength: 60), CreatorFieldError.required);
    expect(requiredText('   ', maxLength: 60), CreatorFieldError.required);
    expect(requiredText('a' * 61, maxLength: 60), CreatorFieldError.tooLong);
    expect(requiredText('ChessQueen', maxLength: 60), isNull);
  });

  test('an email must look like one', () {
    expect(emailError(''), CreatorFieldError.required);
    expect(emailError('queen@'), CreatorFieldError.email);
    expect(emailError('queen@example.com'), isNull);
  });

  test('a country is two letters', () {
    expect(countryError('DE'), isNull);
    expect(countryError('de'), isNull);
    expect(countryError('Germany'), CreatorFieldError.country);
    expect(countryError(''), CreatorFieldError.required);
  });

  test('a channel link is an http link and its audience a whole number', () {
    expect(urlError('https://youtube.com/@queen'), isNull);
    expect(urlError('javascript:alert(1)'), CreatorFieldError.url);
    expect(urlError(''), CreatorFieldError.required);
    expect(audienceError(''), isNull);
    expect(audienceError('12000'), isNull);
    expect(audienceError('12k'), CreatorFieldError.audience);
  });

  test(
    'an application is sent only with all three agreements and a channel',
    () {
      const channel = CreatorPlatformEntry(
        platform: .youtube,
        url: 'https://youtube.com/@queen',
      );

      expect(
        canSubmit(
          platforms: [channel],
          hasAcceptedTerms: true,
          hasAcceptedDataProcessing: true,
          hasPledgedAdDisclosure: true,
        ),
        isTrue,
      );
      expect(
        canSubmit(
          platforms: const [],
          hasAcceptedTerms: true,
          hasAcceptedDataProcessing: true,
          hasPledgedAdDisclosure: true,
        ),
        isFalse,
      );
      expect(
        canSubmit(
          platforms: [channel],
          hasAcceptedTerms: true,
          hasAcceptedDataProcessing: true,
          hasPledgedAdDisclosure: false,
        ),
        isFalse,
      );
    },
  );
}
