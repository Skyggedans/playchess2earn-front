import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';

void main() {
  test('maps About-card identity fields from model to entity', () {
    const model = UserModel(
      id: 7,
      email: 'winged@example.com',
      nickname: 'winged004',
      firstName: 'Lucas',
      lastName: 'Anderson',
      bio: 'Passionate chess enthusiast.',
      fide: '12803084',
      uscf: '30123456',
      ecf: '123456K',
      twitch: 'winged_chess',
      youtube: 'Winged Chess',
      x: '@winged004',
      discord: 'winged004',
    );

    final entity = userModelToUser(model);

    expect(entity.firstName, 'Lucas');
    expect(entity.lastName, 'Anderson');
    expect(entity.bio, 'Passionate chess enthusiast.');
    expect(entity.fide, '12803084');
    expect(entity.uscf, '30123456');
    expect(entity.ecf, '123456K');
    expect(entity.twitch, 'winged_chess');
    expect(entity.youtube, 'Winged Chess');
    expect(entity.x, '@winged004');
    expect(entity.discord, 'winged004');
  });

  test('absent identity fields stay null', () {
    const model = UserModel(id: 1, email: 'a@b.c', nickname: 'anon');

    final entity = userModelToUser(model);

    expect(entity.fide, isNull);
    expect(entity.twitch, isNull);
    expect(entity.x, isNull);
    expect(entity.discord, isNull);
  });

  test('the tier badge rides the wire and is absent below CM', () {
    const titled = UserModel(
      id: 1,
      email: 'a@b.c',
      nickname: 'gm',
      rating: 2600,
      title: 'GM',
    );

    const untitled = UserModel(id: 2, email: 'c@d.e', nickname: 'club');

    // Null, never '': an empty string would draw an empty chip on the header.
    expect(userModelToUser(titled).title, 'GM');
    expect(userModelToUser(untitled).title, isNull);
  });
}
