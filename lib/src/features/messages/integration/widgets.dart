// The two entry points into direct messages.
//
// Consumers: user (the profile header's Message button), sponsor (the brand
// page's "Behind the sponsor" card) and shell (the header inbox icon). Each
// takes nothing but a user id, so no host has to know what a conversation is.
export 'package:playchess2earn/src/features/messages/presentation/widgets/message_button.dart';
export 'package:playchess2earn/src/features/messages/presentation/widgets/messages_button.dart';
