import 'package:playchess2earn/src/core/support/support_chat.dart';

/// Stands in for the Chatwoot widget: records what was opened and how the
/// floating button was asked to look, and answers [open] with [isAvailable].
class FakeSupportChat implements SupportChatBridge {
  FakeSupportChat({this.isAvailable = true});

  final bool isAvailable;

  /// The subject of every open, in order; null for an open without one.
  final List<String?> opened = [];

  /// Every visibility the floating button was asked for, in order.
  final List<bool> bubble = [];

  @override
  Future<bool> open({String? subject}) async {
    opened.add(subject);

    return isAvailable;
  }

  @override
  void setBubbleVisible({required bool isVisible}) => bubble.add(isVisible);
}
