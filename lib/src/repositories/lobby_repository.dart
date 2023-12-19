import 'dart:async';
import 'dart:convert';

import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

class LobbyRepository {
  LobbyRepository({
    required this.stompChannel,
  });

  final StompClientChannel stompChannel;

  Stream<List<Game>> get games {
    return stompChannel.stream.map(
      (frame) {
        if (frame.body != null) {
          final decodedJson =
              jsonDecode(frame.body!) as List<Map<String, dynamic>>;
          final modelList =
              decodedJson.map((json) => GameModel.fromJson(json)).toList();

          return modelList.map((model) => model.toEntity()).toList();
        }

        return List.empty();
      },
    );
  }

  void testSend() {
    stompChannel.sink.add(
      (
        '/app/message/event',
        body: jsonEncode(
          {
            'message': 'test',
          },
        ),
        binaryBody: null,
        headers: null,
      ),
    );
  }
}
