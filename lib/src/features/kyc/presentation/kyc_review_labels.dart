import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/errors/kyc_review_exception.dart';

/// A document type's word in the approve form.
String documentTypeLabel(BuildContext context, KycIdDocumentType type) {
  final t = context.t.kyc.admin.documentTypes;

  return switch (type) {
    .passport => t.passport,
    .idCard => t.idCard,
    .drivingLicence => t.drivingLicence,
    .residencePermit => t.residencePermit,
  };
}

/// The sentence for a failed review read or decision: the server's own when
/// it sent one — a 400 names the field, a 503 the missing fingerprint key —
/// otherwise a generic one.
String reviewErrorMessage(BuildContext context, Object error) {
  final message = error is KycReviewException ? error.message : null;

  if (message != null && message.trim().isNotEmpty) return message;

  return context.t.kyc.admin.failed;
}

/// An enum value's name in the server's SCREAMING_SNAKE case, for a stable
/// key: `duplicateSuspected` → `DUPLICATE_SUSPECTED`.
String wireKeyOf(Enum value) => value.name
    .replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]}')
    .toUpperCase();
