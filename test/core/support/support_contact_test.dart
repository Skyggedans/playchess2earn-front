import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/support_contact.dart';

import '../../support/fake_support_chat.dart';

void main() {
  test('opens the chat with the subject and sends no mail', () async {
    final chat = FakeSupportChat();
    final mails = <Uri>[];
    final contact = SupportContact(
      chat,
      openUrl: (uri) async {
        mails.add(uri);

        return true;
      },
    );

    await contact.contact(subject: 'Withdrawal #12', body: 'ignored');

    expect(chat.opened, ['Withdrawal #12']);
    expect(mails, isEmpty);
  });

  test('without a chat, writes the mail it replaces', () async {
    final chat = FakeSupportChat(isAvailable: false);
    final mails = <Uri>[];
    final contact = SupportContact(
      chat,
      openUrl: (uri) async {
        mails.add(uri);

        return true;
      },
    );

    await contact.contact(subject: 'Broken link', body: 'The link:');

    expect(chat.opened, ['Broken link']);
    expect(mails.single.scheme, 'mailto');
    expect(mails.single.path, 'info@playinchess.com');
    expect(mails.single.queryParameters, {
      'subject': 'Broken link',
      'body': 'The link:',
    });
  });

  test('a mail without a subject carries no empty fields', () {
    expect(supportMailto().toString(), 'mailto:info@playinchess.com');
  });

  test('a brand writes about sponsorship to info@ — the one mailbox there is — '
      'with the subject filled in', () {
    expect(sponsorshipMailto.scheme, 'mailto');
    expect(sponsorshipMailto.path, 'info@playinchess.com');
    expect(sponsorshipMailto.queryParameters['subject'], 'Sponsorship');
  });
}
