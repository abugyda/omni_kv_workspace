import 'package:omni_kv/omni_kv.dart';
import 'package:test/test.dart';

/// Persistent adapter that behaves like the bundled ones: an unscoped clear is
/// refused unless explicitly allowed.
final class _GuardedPersistentAdapter
    with SequentialKvBatchAdapter<ReadWriteClearBatchKvCapability>
    implements ReadWriteClearBatchKvAdapter<ReadWriteClearBatchKvCapability> {
  new({this.codec = const MemoryKvCodec(), this.failWrites = false});

  @override
  final KvCodec codec;
  final bool failWrites;
  final Map<String, Object?> values = <String, Object?>{};
  bool closed = false;

  @override
  Future<Object?> read(String key) async => values[key];

  @override
  Future<bool> contains(String key) async => values.containsKey(key);

  @override
  Future<void> write(String key, Object? value) async {
    if (failWrites) throw StateError('disk full');
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  Future<void> clear({bool allowUnscoped = false}) async {
    ensureScopedClearAllowed(
      isScoped: codec.isScoped,
      allowUnscoped: allowUnscoped,
      adapterName: '_GuardedPersistentAdapter',
    );
    values.clear();
  }

  @override
  Future<void> close() async => closed = true;
}

void main() {
  group('CachedKvAdapter.clear', () {
    for (final policy in CachedKvWritePolicy.values) {
      test('refuses an unscoped clear up front (${policy.name})', () async {
        final persistent = _GuardedPersistentAdapter();
        final primary = MemoryKvAdapter();
        final cache = CachedKvAdapter(
          primary: primary,
          persistent: persistent,
          writePolicy: policy,
        );
        await cache.write('token', 'abc');
        await cache.flush();

        await expectLater(cache.clear(), throwsA(isA<UnsafeClearKvException>()));

        // Nothing was cleared on either side and no deferred failure is left
        // behind to surface on an unrelated read.
        expect(await primary.contains('token'), isTrue);
        expect(persistent.values, <String, Object?>{'token': 'abc'});
        expect(await cache.read('other'), isNull);
        expect(await cache.read('token'), 'abc');
        await cache.close();
      });

      test('clears both sides when the clear is allowed (${policy.name})', () async {
        final persistent = _GuardedPersistentAdapter();
        final primary = MemoryKvAdapter();
        final cache = CachedKvAdapter(
          primary: primary,
          persistent: persistent,
          writePolicy: policy,
        );
        await cache.write('token', 'abc');

        await cache.clear(allowUnscoped: true);
        await cache.flush();

        expect(await primary.contains('token'), isFalse);
        expect(persistent.values, isEmpty);
        expect(await cache.read('token'), isNull);
        await cache.close();
      });
    }

    test('a scoped persistent codec needs no opt-in', () async {
      final persistent = _GuardedPersistentAdapter(
        codec: const MemoryKvCodec(prefix: 'app.'),
      );
      final cache = CachedKvAdapter(primary: MemoryKvAdapter(), persistent: persistent);
      await cache.write('token', 'abc');

      await cache.clear();
      await cache.flush();

      expect(persistent.values, isEmpty);
      await cache.close();
    });
  });

  group('CachedKvAdapter.close', () {
    test('closes both adapters even when a write-behind failure is pending', () async {
      final persistent = _GuardedPersistentAdapter(failWrites: true);
      final primary = MemoryKvAdapter();
      final cache = CachedKvAdapter(primary: primary, persistent: persistent);
      await cache.write('token', 'abc');

      await expectLater(cache.close(), throwsA(isA<WriteBehindKvException>()));

      expect(persistent.closed, isTrue);
      expect(() => primary.read('token'), throwsStateError);
    });
  });
}
