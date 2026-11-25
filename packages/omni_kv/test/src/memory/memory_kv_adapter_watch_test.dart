import 'package:omni_kv/omni_kv.dart';
import 'package:test/test.dart';

void main() {
  group('MemoryKvAdapter.watch listener lifecycle', () {
    late MemoryKvAdapter adapter;

    setUp(() => adapter = MemoryKvAdapter());
    tearDown(() => adapter.close());

    test('a stream obtained before another listener cancels keeps emitting', () async {
      // The order a rebuilding StreamBuilder uses: the next stream is created
      // while the previous subscription is still active, then the previous
      // one is cancelled and the next one is listened to.
      final first = adapter.watch('theme').listen((_) {});
      final next = adapter.watch('theme');
      await first.cancel();

      final received = <Object?>[];
      var done = false;
      final second = next.listen(
        (change) => received.add(change.value),
        onDone: () => done = true,
      );

      await adapter.write('theme', 'dark');
      await Future<void>.delayed(Duration.zero);

      expect(done, isFalse);
      expect(received, <Object?>['dark']);
      await second.cancel();
    });

    test('a key can be watched again after every listener cancelled', () async {
      final first = adapter.watch('theme').listen((_) {});
      await first.cancel();

      final received = <Object?>[];
      final second = adapter.watch('theme').listen((change) => received.add(change.value));
      await adapter.write('theme', 'light');
      await Future<void>.delayed(Duration.zero);

      expect(received, <Object?>['light']);
      await second.cancel();
    });

    test('only emits changes for the watched key', () async {
      final received = <String>[];
      final subscription = adapter.watch('theme').listen((change) => received.add(change.key));

      await adapter.write('theme', 'dark');
      await adapter.write('theme.variant', 'dim');
      await adapter.write('other', 1);
      await adapter.remove('theme');
      await Future<void>.delayed(Duration.zero);

      expect(received, <String>['theme', 'theme']);
      await subscription.cancel();
    });

    test('watch streams complete when the adapter is closed', () async {
      final local = MemoryKvAdapter();
      final completion = expectLater(local.watch('theme'), emitsDone);

      await local.close();
      await completion;
    });
  });
}
