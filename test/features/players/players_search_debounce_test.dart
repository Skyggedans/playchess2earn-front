import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';

/// Typing filters as you go, which is a request per keystroke unless something
/// stops it. The debounce lives in the notifier precisely so it can be tested
/// here, without a widget.
void main() {
  late ProviderContainer container;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  PlayersSearchSelection notifier() =>
      container.read(playersSearchSelectionProvider.notifier);

  testWidgets('a word typed quickly commits once', (tester) async {
    final seen = <String>[];

    container.listen(
      playersSearchSelectionProvider,
      (_, next) => seen.add(next),
      fireImmediately: false,
    );

    notifier().type('mag');
    await tester.pump(const Duration(milliseconds: 100));
    notifier().type('magn');
    await tester.pump(const Duration(milliseconds: 100));
    notifier().type('magnus');
    await tester.pump(playersSearchDebounce + const Duration(milliseconds: 20));

    expect(seen, ['magnus']);
  });

  testWidgets('Enter does not wait', (tester) async {
    notifier().type('mag');
    notifier().submit('magnus');

    expect(container.read(playersSearchSelectionProvider), 'magnus');

    // And the keystroke that was still in flight does not land afterwards.
    await tester.pump(playersSearchDebounce + const Duration(milliseconds: 20));

    expect(container.read(playersSearchSelectionProvider), 'magnus');
  });

  testWidgets('clearing cancels a pending keystroke', (tester) async {
    notifier().submit('magnus');
    notifier().type('carlsen');
    notifier().clear();

    await tester.pump(playersSearchDebounce + const Duration(milliseconds: 20));

    expect(container.read(playersSearchSelectionProvider), '');
  });

  test('whitespace is not a search', () {
    notifier().submit('  magnus  ');

    expect(container.read(playersSearchSelectionProvider), 'magnus');
  });

  testWidgets('resetting the filters clears the search too', (tester) async {
    notifier().submit('magnus');

    container.read(playersFilterSelectionProvider.notifier).reset();

    expect(container.read(playersSearchSelectionProvider), '');
  });
}
