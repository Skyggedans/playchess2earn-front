import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/piece_mark.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/tile_avatar.dart';

/// The avatar has to survive not having one.
///
/// It is drawn sixteen times on the players table and in every chat row, so
/// there is no room for a spinner or a broken-image box: a picture that is
/// missing and a picture that failed to load are the same thing to look at, and
/// both fall back to the piece the name always had.
Future<void> _pump(WidgetTester tester, String? imageUrl) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: Center(
          child: TileAvatar(name: 'winged004', imageUrl: imageUrl),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('no picture draws the name\'s piece', (tester) async {
    await _pump(tester, null);

    expect(find.byType(PieceMark), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('an empty string is the same as none', (tester) async {
    // What an unset `avatarUrl` looks like once a DTO has been through a
    // round trip that turns null into ''.
    await _pump(tester, '');

    expect(find.byType(PieceMark), findsOneWidget);
  });

  testWidgets('a picture that will not load falls back to the piece', (
    tester,
  ) async {
    await _pump(tester, 'https://example.invalid/nope.png');

    // The request fails in the test binding, which is the case being pinned:
    // `errorBuilder` returns the same mark rather than leaving a hole.
    await tester.pumpAndSettle();

    expect(find.byType(PieceMark), findsOneWidget);
  });
}
