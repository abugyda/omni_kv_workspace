import 'package:flutter_test/flutter_test.dart';
import 'package:omni_kv/omni_kv.dart';
import 'package:omni_kv_shared_preferences/omni_kv_shared_preferences.dart';
import 'package:omni_kv_testing/omni_kv_testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

/// Returns string lists the way the Windows, Linux, iOS and macOS
/// implementations do from `getPreferences`: as an untyped `List<Object?>`.
/// Only the Android implementation casts them to `List<String>`.
base class _UntypedListPreferences extends InMemorySharedPreferencesAsync {
  new() : super.empty();

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async {
    final preferences = await super.getPreferences(parameters, options);
    return <String, Object>{
      for (final entry in preferences.entries)
        entry.key: entry.value is List ? List<Object?>.of(entry.value as List) : entry.value,
    };
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesKvAdapter conformance', () {
    runPersistentKvAdapterTests<SharedPreferencesKvAdapter>(
      createAdapter: () async {
        SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
        return SharedPreferencesKvAdapter(SharedPreferencesAsync());
      },
    );
  });

  group('SharedPreferencesKvAdapter semantics', () {
    late SharedPreferencesAsync preferences;
    late KeyValue<SharedPreferencesKvAdapter> kv;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
      preferences = SharedPreferencesAsync();
      kv = KeyValue(SharedPreferencesKvAdapter(preferences));
    });

    test('rejects complex types without a key converter', () async {
      expect(
        () => kv.test(.mapVal).write({'key': 'value'}),
        throwsA(isA<UnsupportedValueKvException>()),
      );
    });

    test('string lists read back typed when the platform returns List<Object?>', () async {
      SharedPreferencesAsyncPlatform.instance = _UntypedListPreferences();
      final adapter = SharedPreferencesKvAdapter(SharedPreferencesAsync());
      final untyped = KeyValue(adapter);

      await untyped.test(.listVal).write(<String>['a', 'b']);

      final list = await untyped.test(.listVal).read();
      expect(list, isA<List<String>>());
      expect(list, <String>['a', 'b']);
      expect(await adapter.read(TestKey.listVal.name), isA<List<String>>());
    });

    test('scoped clear preserves unrelated keys', () async {
      final scoped = KeyValue(
        SharedPreferencesKvAdapter(
          preferences,
          codec: const SharedPreferencesKvCodec(prefix: 'app.'),
        ),
      );
      await preferences.setString('other.key', 'keep');
      await scoped.test(.stringVal).write('remove');

      await scoped.clear();

      expect(await preferences.getString('other.key'), 'keep');
      expect(await scoped.test(.stringVal).exists(), isFalse);
    });
  });
}
