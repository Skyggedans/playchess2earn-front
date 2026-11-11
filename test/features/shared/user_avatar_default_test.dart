import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

Future<void> _pump(WidgetTester tester, Widget avatar) => tester.pumpWidget(
  MaterialApp(
    theme: darkTheme,
    home: Scaffold(body: Center(child: avatar)),
  ),
);

/// EG-733: everybody without a picture was the same brown knight, so a chat, a
/// standings table and a list of seats were columns of one face.
void main() {
  testWidgets('a player with no picture gets the piece their name picks', (
    tester,
  ) async {
    await _pump(tester, const UserAvatar(nickname: 'magnus', size: 28));

    expect(find.byType(TileAvatar), findsOneWidget);
    expect(tester.getSize(find.byType(TileAvatar)), const Size(28, 28));
    expect(tester.widget<TileAvatar>(find.byType(TileAvatar)).name, 'magnus');
  });

  testWidgets('an avatar nobody named keeps the plain mark', (tester) async {
    await _pump(tester, const UserAvatar(size: 28));

    expect(find.byType(TileAvatar), findsNothing);
    expect(find.byType(SvgPicture), findsOneWidget);
  });
}
