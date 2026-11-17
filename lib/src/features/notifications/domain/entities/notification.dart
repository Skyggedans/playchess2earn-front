import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_cta.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_priority.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

part 'notification.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class Notification with _$Notification {
  const factory Notification({
    required int id,
    required NotificationType type,
    required DateTime createdAt,
    String? message,
    User? fromUser,
    User? toUser,
    Game? lobbyGame,

    /// Whether the user has seen it.
    ///
    /// Non-nullable with a `false` default: it used to be `bool?`, and the
    /// badge counted `read == false`, so anything arriving without the flag was
    /// silently left out of the count it was supposed to be in.
    @Default(false) bool read,

    /// The band the tile is styled by. Defaults to the quiet one so an
    /// unrecognised wire value can never shout.
    @Default(NotificationPriority.fyi) NotificationPriority priority,

    /// The client route tapping the tile opens, composed server-side.
    String? link,

    /// The row's second line — what is at stake, under the headline (mockup
    /// `.nf-meta`). Composed server-side; null from an older server and for a
    /// type with nothing to add.
    String? meta,

    /// When the thing the row offers runs out — a tournament's start. The
    /// tile counts down to it while it is ahead. Null when nothing expires.
    DateTime? deadline,

    /// The button the row offers, which follows [link]. Null for none.
    NotificationCta? cta,
  }) = _Notification;
}
