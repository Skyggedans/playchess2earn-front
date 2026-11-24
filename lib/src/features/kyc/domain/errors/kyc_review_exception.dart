/// The server turned a review read or decision away (EG-844).
///
/// [message] is the server's own sentence when it sent one — a 400 names the
/// field it refused, a 503 says the fingerprint key is not configured — and is
/// shown as it is, because the client has no better wording for either.
class KycReviewException implements Exception {
  const KycReviewException({this.statusCode, this.message});

  final int? statusCode;
  final String? message;

  /// A refusal rather than a fault: asking again changes nothing.
  bool get isRefusal => statusCode != null && statusCode! < 500;

  @override
  String toString() => 'KycReviewException($statusCode)';
}
