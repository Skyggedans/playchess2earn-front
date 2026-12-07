import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';

/// What is wrong with one field of the creator program's form (EG-875); the
/// page turns it into words. The rules mirror the server's DTO.
enum CreatorFieldError { required, tooLong, email, country, url, audience }

final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _country = RegExp(r'^[A-Za-z]{2}$');
final _url = RegExp(r'^https?://\S+$');
final _wholeNumber = RegExp(r'^\d{1,12}$');

CreatorFieldError? requiredText(String value, {required int maxLength}) {
  final text = value.trim();

  if (text.isEmpty) return .required;

  return text.length > maxLength ? .tooLong : null;
}

CreatorFieldError? emailError(String value) {
  final text = value.trim();

  if (text.isEmpty) return .required;

  if (text.length > 254) return .tooLong;

  return _email.hasMatch(text) ? null : .email;
}

CreatorFieldError? countryError(String value) {
  final text = value.trim();

  if (text.isEmpty) return .required;

  return _country.hasMatch(text) ? null : .country;
}

CreatorFieldError? urlError(String value) {
  final text = value.trim();

  if (text.isEmpty) return .required;

  if (text.length > 500) return .tooLong;

  return _url.hasMatch(text) ? null : .url;
}

/// An audience is optional, but a whole number when given.
CreatorFieldError? audienceError(String value) {
  final text = value.trim();

  if (text.isEmpty) return null;

  return _wholeNumber.hasMatch(text) ? null : .audience;
}

bool canSubmit({
  required List<CreatorPlatformEntry> platforms,
  required bool hasAcceptedTerms,
  required bool hasAcceptedDataProcessing,
  required bool hasPledgedAdDisclosure,
}) =>
    platforms.isNotEmpty &&
    hasAcceptedTerms &&
    hasAcceptedDataProcessing &&
    hasPledgedAdDisclosure;
