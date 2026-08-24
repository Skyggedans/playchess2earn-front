import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/messages/data/mappers/messages_mapper.dart';
import 'package:playchess2earn/src/features/messages/data/models/messages.dart';

/// Real responses from `GET /messages/conversations` and
/// `POST /messages/conversations`, captured verbatim from the running backend
/// on 2026-08-24 rather than written by hand.
///
/// Two shapes on purpose: a thread that has been written in, and one opened
/// from a profile that nobody has written in yet. Jackson omits every null, so
/// the second carries neither `lastMessageAt` nor `lastMessagePreview` — the
/// state a hand-written fixture would never have thought to include.
const _inboxWritten = '''
[{"id":1,"otherUser":{"id":900458,"n":"dmE2EB","r":["USER"],"en":true,"ra":1500,"rp":80},
  "lastMessageAt":1787602063202,"lastMessagePreview":"Second line of the burst","unreadCount":0}]
''';

const _inboxFresh = '''
[{"id":1,"otherUser":{"id":900458,"n":"dmE2EB","r":["USER"],"en":true,"ra":1500,"rp":80},"unreadCount":0}]
''';

const _opened =
    '{"id":1,"otherUser":{"id":900458,"n":"dmE2EB","r":["USER"],"en":true,"ra":1500,"rp":80},'
    '"roomKey":"dm:900457:900458"}';

List<dynamic> _rows(String json) => jsonDecode(json) as List;

void main() {
  test('a written thread carries its preview and its clock', () {
    final row = conversationSummaryModelToEntity(
      ConversationSummaryModel.fromJson(
        _rows(_inboxWritten).first as Map<String, dynamic>,
      ),
    );

    expect(row.id, 1);
    expect(row.otherUser?.nickname, 'dmE2EB');
    expect(row.lastMessagePreview, 'Second line of the burst');
    expect(row.lastMessageAt?.millisecondsSinceEpoch, 1787602063202);
    expect(row.unreadCount, 0);
  });

  // Opening a thread from a profile creates it before a word is typed. The
  // epoch here would sort a brand-new thread to the bottom of the inbox as
  // though it were ancient.
  test('a thread nobody has written in omits both keys entirely', () {
    final json = _rows(_inboxFresh).first as Map<String, dynamic>;

    expect(json.containsKey('lastMessageAt'), isFalse);
    expect(json.containsKey('lastMessagePreview'), isFalse);

    final row = conversationSummaryModelToEntity(
      ConversationSummaryModel.fromJson(json),
    );

    expect(row.lastMessageAt, isNull);
    expect(row.lastMessagePreview, isNull);
  });

  test('an opened thread carries the id the route is built from', () {
    final entity = conversationModelToEntity(
      ConversationModel.fromJson(jsonDecode(_opened) as Map<String, dynamic>),
    );

    expect(entity.id, 1);
    expect(entity.roomKey, 'dm:900457:900458');
    expect(entity.otherUser?.nickname, 'dmE2EB');
  });
}
