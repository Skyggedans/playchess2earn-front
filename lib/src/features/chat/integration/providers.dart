// The live room, for a host that needs to know what is in it rather than only
// to draw it. Consumer: messages — the thread screen watches the room it is
// already showing, so a message arriving while it is open marks the thread
// read again.
export 'package:playchess2earn/src/features/chat/application/providers.dart'
    show chatControllerProvider;
export 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
