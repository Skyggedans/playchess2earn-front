import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_mute.freezed.dart';

/// The chat mute in force on the signed-in user's account — a sanction created
/// by a GUILTY Tribunal verdict on a CHAT_ABUSE case.
///
/// Present only on `/user/@me`, like [AccountLock]: a mute is something done to
/// a person, and reading their profile must not disclose it.
///
/// [until] null means permanent — only a successful appeal lifts it.
@Freezed(fromJson: false, toJson: false)
abstract class ChatMute with _$ChatMute {
  const factory ChatMute({
    required String reason,
    required DateTime mutedAt,
    DateTime? until,
    int? caseId,
  }) = _ChatMute;
}
