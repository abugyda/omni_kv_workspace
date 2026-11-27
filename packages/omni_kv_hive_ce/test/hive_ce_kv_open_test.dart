import 'package:omni_kv/omni_kv.dart';
import 'package:omni_kv_hive_ce/omni_kv_hive_ce.dart';
import 'package:test/test.dart';

void main() {
  test('HiveCeKv.open returns isolated memory stores on VM when initialize is omitted', () async {
    final first = await HiveCeKv.open(prefix: 'test.');
    final second = await HiveCeKv.open(prefix: 'test.');
    addTearDown(first.close);
    addTearDown(second.close);

    const key = KvKey<bool>('flag', defaultValue: false);
    await first(key).write(true);
    expect(await first(key).read(), isTrue);
    expect(await second(key).read(), isFalse);
  });

  test('HiveCeKv.open falls back to memory when initialize fails', () async {
    final kv = await HiveCeKv.open(
      initialize: () => throw StateError('storage unavailable'),
    );
    addTearDown(kv.close);

    expect(kv.adapter, isA<MemoryKvAdapter>());
  });
}
