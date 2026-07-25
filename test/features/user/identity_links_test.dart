import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/identity_links.dart';

User _user({
  String? fide,
  String? uscf,
  String? ecf,
  String? lichess,
  String? chessdotcom,
  String? twitch,
  String? youtube,
  String? x,
  String? discord,
}) => User(
  id: 1,
  email: 'a@b.c',
  nickname: 'winged004',
  fide: fide,
  uscf: uscf,
  ecf: ecf,
  lichess: lichess,
  chessdotcom: chessdotcom,
  twitch: twitch,
  youtube: youtube,
  x: x,
  discord: discord,
);

void main() {
  test('returns all links, federations before socials', () {
    final links = identityLinksOf(
      _user(
        fide: '12803084',
        uscf: '30123456',
        ecf: '123456K',
        twitch: 'winged_chess',
        youtube: 'Winged Chess',
        x: '@winged004',
        discord: 'winged004',
      ),
    );

    expect(links.map((link) => link.kind).toList(), [
      IdentityLinkKind.fide,
      IdentityLinkKind.uscf,
      IdentityLinkKind.ecf,
      IdentityLinkKind.twitch,
      IdentityLinkKind.youtube,
      IdentityLinkKind.x,
      IdentityLinkKind.discord,
    ]);
    expect(links.first.value, '12803084');
  });

  test('drops null and blank fields, preserving order', () {
    final links = identityLinksOf(_user(fide: '12803084', x: '@winged004'));

    expect(links.map((link) => link.kind).toList(), [
      IdentityLinkKind.fide,
      IdentityLinkKind.x,
    ]);
  });

  test('trims whitespace and drops whitespace-only values', () {
    final links = identityLinksOf(_user(fide: '  12803084  ', uscf: '   '));

    expect(links.length, 1);
    expect(links.single.kind, IdentityLinkKind.fide);
    expect(links.single.value, '12803084');
  });

  test('no identity fields yields an empty list', () {
    expect(identityLinksOf(_user()), isEmpty);
  });

  test('federation labels prefix; social labels are empty', () {
    expect(IdentityLinkKind.fide.label, 'FIDE');
    expect(IdentityLinkKind.uscf.label, 'USCF');
    expect(IdentityLinkKind.ecf.label, 'ECF');
    expect(IdentityLinkKind.twitch.label, isEmpty);
    expect(IdentityLinkKind.discord.label, isEmpty);
  });

  test('lichess/chess.com render after the federations with their labels', () {
    final links = identityLinksOf(
      _user(fide: '12803084', lichess: 'magnus', chessdotcom: 'hikaru'),
    );

    expect(links.map((link) => link.kind).toList(), [
      IdentityLinkKind.fide,
      IdentityLinkKind.lichess,
      IdentityLinkKind.chessdotcom,
    ]);
    expect(IdentityLinkKind.lichess.label, 'Lichess');
    expect(IdentityLinkKind.chessdotcom.label, 'Chess.com');
  });
}
