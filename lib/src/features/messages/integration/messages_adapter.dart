// Public cross-feature hook to refresh the inbox and the header mail badge.
// Consumer: the notifications feature calls it when a DIRECT_MESSAGE row
// arrives over STOMP, because that bell row is the only always-on signal a DM
// has — the thread's own topic is per-conversation, and nothing subscribes to
// a conversation you have not opened.
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Invalidate the inbox list and the unread count so both refetch.
///
/// The backend debounces `DIRECT_MESSAGE` to one bell row per unread run, so
/// this fires on the first message of a burst and not on the rest of it: the
/// badge lights immediately and is exact again on the next arrival or as soon
/// as the thread is opened. Making it exact mid-burst needs a cheap
/// undebounced tick from the server, which is not a client change.
void refreshMessages(Ref ref) {
  ref.invalidate(conversationsProvider);
  ref.invalidate(unreadMessagesCountProvider);
}
