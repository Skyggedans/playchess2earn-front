/// How loudly a notification presents itself — the three bands the tiles are
/// styled by (mockup `NOTIF_PRIOS`).
///
/// Decided by the server and carried on the wire rather than re-derived here:
/// the ranking is one decision, and a copy of the table in each client drifts
/// the first time a type is reclassified.
///
/// [unknown] is client-only, mirroring [NotificationType.unknown]: a band this
/// build doesn't recognise renders quietly instead of taking the stream down.
enum NotificationPriority {
  /// Something is waiting on the user and will expire or time out.
  actNow,

  /// Money moved. Always carries an amount.
  money,

  /// For the record.
  fyi,

  unknown,
}
