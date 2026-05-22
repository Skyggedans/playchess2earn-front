import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

enum ParticipantTrackType { kUserMedia, kScreenShare }

extension ParticipantTrackTypeExt on ParticipantTrackType {
  TrackSource get lkVideoSourceType =>
      const <ParticipantTrackType, TrackSource>{
        .kUserMedia: .camera,
        .kScreenShare: .screenShareVideo,
      }[this]!;

  TrackSource get lkAudioSourceType =>
      const <ParticipantTrackType, TrackSource>{
        .kUserMedia: .microphone,
        .kScreenShare: .screenShareAudio,
      }[this]!;
}

class ParticipantTrack {
  ParticipantTrack({required this.participant, this.type = .kUserMedia});
  Participant participant;
  final ParticipantTrackType type;
}

class ParticipantInfoWidget extends StatelessWidget {
  final String? title;
  final bool audioAvailable;
  final ConnectionQuality connectionQuality;
  final bool isScreenShare;
  final bool enabledE2EE;

  const ParticipantInfoWidget({
    this.title,
    this.audioAvailable = true,
    this.connectionQuality = .unknown,
    this.isScreenShare = false,
    this.enabledE2EE = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Container(
    color: Colors.black.withOpacity(0.3),
    padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
    child: Row(
      mainAxisAlignment: .end,
      crossAxisAlignment: .center,
      children: [
        if (title != null) Flexible(child: Text(title!, overflow: .ellipsis)),
        isScreenShare
            ? const Padding(
                padding: EdgeInsets.only(left: 5),
                child: Icon(Icons.monitor, color: Colors.white, size: 16),
              )
            : Padding(
                padding: const EdgeInsets.only(left: 5),
                child: Icon(
                  audioAvailable ? Icons.mic : Icons.mic_off,
                  color: audioAvailable ? Colors.white : Colors.red,
                  size: 16,
                ),
              ),
        if (connectionQuality != .unknown)
          Padding(
            padding: const EdgeInsets.only(left: 5),
            child: Icon(
              connectionQuality == .poor ? Icons.wifi_off_outlined : Icons.wifi,
              color: const <ConnectionQuality, Color>{
                .excellent: Colors.green,
                .good: Colors.orange,
                .poor: Colors.red,
              }[connectionQuality],
              size: 16,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(left: 5),
          child: Icon(
            enabledE2EE ? Icons.lock : Icons.lock_open,
            color: enabledE2EE ? Colors.green : Colors.red,
            size: 16,
          ),
        ),
      ],
    ),
  );
}
