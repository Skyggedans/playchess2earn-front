import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/pocket_bar.dart';

const _square = 60.0;

/// The hand beside a square the test drops onto, recording what lands.
Widget _harness({
  required IMap<Piece, int> pockets,
  dc.Side side = .white,
  PieceRole? selected,
  ValueChanged<PieceRole?>? onSelect,
  List<dc.Piece>? dropped,
}) => TranslationProvider(
  child: MaterialApp(
    home: Scaffold(
      body: Column(
        children: [
          PocketBar(
            side: side,
            pockets: pockets,
            pieceAssets: cg.PieceSet.merida.assets,
            squareSize: _square,
            selected: selected,
            onSelect: onSelect,
          ),
          const SizedBox(height: 100),
          DragTarget<dc.Piece>(
            onAcceptWithDetails: (details) => dropped?.add(details.data),
            builder: (context, _, _) => const SizedBox(
              key: ValueKey('square'),
              width: _square,
              height: _square,
            ),
          ),
        ],
      ),
    ),
  ),
);

Future<void> _drag(WidgetTester tester, String role) async {
  final from = tester.getCenter(find.byKey(E2eKeys.pocketSlot('white', role)));
  final to = tester.getCenter(find.byKey(const ValueKey('square')));
  final gesture = await tester.startGesture(from);

  await tester.pump();
  await gesture.moveTo(Offset.lerp(from, to, 0.5)!);
  await tester.pump();
  await gesture.moveTo(to);
  await tester.pump();
  await gesture.up();
  await tester.pump();
}

String? _count(WidgetTester tester, String side, String role) {
  final badge = find.descendant(
    of: find.byKey(E2eKeys.pocketCount(side, role)),
    matching: find.byType(Text),
  );

  return badge.evaluate().isEmpty ? null : tester.widget<Text>(badge).data;
}

void main() {
  testWidgets('shows every role a hand can hold, with what it holds', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(pockets: {Piece.whitePawn: 2, Piece.whiteKnight: 1}.lock),
    );

    for (final role in ['pawn', 'knight', 'bishop', 'rook', 'queen']) {
      expect(find.byKey(E2eKeys.pocketSlot('white', role)), findsOneWidget);
    }

    expect(_count(tester, 'white', 'pawn'), '2');
    expect(_count(tester, 'white', 'knight'), '1');
    expect(_count(tester, 'white', 'queen'), isNull);
  });

  testWidgets("counts only its own side's pieces", (tester) async {
    await tester.pumpWidget(
      _harness(
        side: .black,
        pockets: {Piece.whitePawn: 2, Piece.blackBishop: 1}.lock,
      ),
    );

    expect(_count(tester, 'black', 'pawn'), isNull);
    expect(_count(tester, 'black', 'bishop'), '1');
  });

  testWidgets('a piece of the own hand is dragged onto a square', (
    tester,
  ) async {
    final dropped = <dc.Piece>[];

    await tester.pumpWidget(
      _harness(
        pockets: {Piece.whiteKnight: 1}.lock,
        onSelect: (_) {},
        dropped: dropped,
      ),
    );

    await _drag(tester, 'knight');

    expect(dropped, [const dc.Piece(color: .white, role: .knight)]);
  });

  testWidgets('a hand that only shows, and an empty slot, drag nothing', (
    tester,
  ) async {
    final dropped = <dc.Piece>[];

    await tester.pumpWidget(
      _harness(pockets: {Piece.whiteKnight: 1}.lock, dropped: dropped),
    );

    await _drag(tester, 'knight');

    await tester.pumpWidget(
      _harness(
        pockets: {Piece.whiteKnight: 1}.lock,
        onSelect: (_) {},
        dropped: dropped,
      ),
    );

    await _drag(tester, 'rook');

    expect(dropped, isEmpty);
  });

  // A piece chosen by a tap lays a layer over the board for the next tap;
  // left standing, it would also catch the drop of a piece dragged instead.
  testWidgets('a drag lets a tap-chosen piece go', (tester) async {
    final chosen = <PieceRole?>[];

    await tester.pumpWidget(
      _harness(
        pockets: {Piece.whitePawn: 1, Piece.whiteKnight: 1}.lock,
        selected: .pawn,
        onSelect: chosen.add,
      ),
    );

    await _drag(tester, 'knight');

    expect(chosen, [null]);
  });

  testWidgets('a tap chooses a piece, and a tap on the chosen one lets go', (
    tester,
  ) async {
    final chosen = <PieceRole?>[];

    await tester.pumpWidget(
      _harness(pockets: {Piece.whitePawn: 1}.lock, onSelect: chosen.add),
    );
    await tester.tap(find.byKey(E2eKeys.pocketSlot('white', 'pawn')));

    await tester.pumpWidget(
      _harness(
        pockets: {Piece.whitePawn: 1}.lock,
        selected: .pawn,
        onSelect: chosen.add,
      ),
    );
    await tester.tap(find.byKey(E2eKeys.pocketSlot('white', 'pawn')));

    expect(chosen, [PieceRole.pawn, null]);
  });
}
