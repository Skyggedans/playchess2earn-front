import 'package:freezed_annotation/freezed_annotation.dart';

part 'account_lock.freezed.dart';

/// The lock in force on the signed-in user's account — an explicit sanction
/// created by a GUILTY Tribunal verdict, not a reputation band. It is present
/// only on `/user/@me`; a visitor's `/user/{nickname}` never carries one, so a
/// locked player's public profile renders like anyone else's.
///
/// [lockedUntil] null means permanent — only a successful appeal lifts it.
@Freezed(fromJson: false, toJson: false)
abstract class AccountLock with _$AccountLock {
  const factory AccountLock({
    required String reason,
    required DateTime lockedAt,
    DateTime? lockedUntil,
    int? caseId,
  }) = _AccountLock;
}
