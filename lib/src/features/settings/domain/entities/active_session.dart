/// One active login session for the signed-in user, shown in Settings →
/// Security. [isCurrent] marks the device making the request.
class ActiveSession {
  const ActiveSession({
    required this.id,
    required this.deviceName,
    required this.userAgent,
    required this.lastActiveAt,
    required this.isCurrent,
  });

  final String id;
  final String? deviceName;
  final String? userAgent;
  final DateTime lastActiveAt;
  final bool isCurrent;
}
