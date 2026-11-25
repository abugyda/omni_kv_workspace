import 'dart:convert';

import 'package:omni_kv/omni_kv.dart';
import 'package:test/test.dart';

/// A backend that reports a key as present and then loses it before the read,
/// as a concurrent `remove` between the two calls would.
final class _VanishingKvAdapter implements ReadKvAdapter<ReadKvCapability> {
  new({required this.stillPresentAfterRead});

  final bool stillPresentAfterRead;
  var _containsCalls = 0;

  @override
  KvCodec get codec => const MemoryKvCodec();

  @override
  Future<bool> contains(String key) async => _containsCalls++ == 0 || stillPresentAfterRead;

  @override
  Future<Object?> read(String key) async => null;
}

void main() {
  group('KvKey collection decoding', () {
    test('restores list element types lost by the storage backend', () {
      const strings = KvKey<List<String>>('tags', defaultValue: <String>[]);
      const ints = KvKey<List<int>>.required('ints');
      const doubles = KvKey<List<double>>.required('doubles');
      const flags = KvKey<List<bool>>.required('flags');
      const nullable = KvKey<List<String>?>('maybe', defaultValue: null);

      expect(
        strings.decode(<dynamic>['a', 'b'], isPresent: true),
        isA<List<String>>().having((list) => list, 'items', <String>['a', 'b']),
      );
      expect(strings.decode(<dynamic>[], isPresent: true), isA<List<String>>());
      expect(ints.decode(<Object?>[1, 2], isPresent: true), isA<List<int>>());
      expect(
        doubles.decode(<dynamic>[1, 2.5], isPresent: true),
        isA<List<double>>().having((list) => list, 'items', <double>[1, 2.5]),
      );
      expect(flags.decode(<dynamic>[true, false], isPresent: true), isA<List<bool>>());
      expect(nullable.decode(<dynamic>['a'], isPresent: true), isA<List<String>>());
    });

    test('restores map types lost by the storage backend', () {
      const json = KvKey<Map<String, dynamic>>.required('json');
      const strings = KvKey<Map<String, String>>.required('strings');

      final decoded = json.decode(
        <dynamic, dynamic>{'role': 'admin', 'level': 3},
        isPresent: true,
      );
      expect(decoded, isA<Map<String, dynamic>>());
      expect(decoded, <String, dynamic>{'role': 'admin', 'level': 3});

      expect(
        strings.decode(<String, dynamic>{'a': 'b'}, isPresent: true),
        isA<Map<String, String>>(),
      );
    });

    test('keeps already typed and loosely typed values untouched', () {
      const strings = KvKey<List<String>>.required('tags');
      const loose = KvKey<List<Object?>>.required('loose');
      const objects = KvKey<List<Object>>.required('objects');

      final typed = <String>['a'];
      expect(strings.decode(typed, isPresent: true), same(typed));

      final mixed = <dynamic>['a', 1, null];
      expect(loose.decode(mixed, isPresent: true), same(mixed));
      expect(objects.decode(<dynamic>['a', 1], isPresent: true), <Object>['a', 1]);
    });

    test('still reports mismatched elements as TypeKvException', () {
      const strings = KvKey<List<String>>.required('tags');
      const json = KvKey<Map<String, dynamic>>.required('json');

      expect(
        () => strings.decode(<dynamic>['a', 1], isPresent: true),
        throwsA(isA<TypeKvException>()),
      );
      expect(
        () => json.decode(<dynamic, dynamic>{1: 'a'}, isPresent: true),
        throwsA(isA<TypeKvException>()),
      );
      expect(
        () => strings.decode('not a list', isPresent: true),
        throwsA(isA<TypeKvException>()),
      );
    });

    test('typed lists round-trip through EncryptedKvCodec', () async {
      final kv = KeyValue(
        MemoryKvAdapter(
          codec: EncryptedKvCodec(
            delegate: const MemoryKvCodec(),
            onEncrypt: (value) => base64Encode(utf8.encode(value)),
            onDecrypt: (value) => utf8.decode(base64Decode(value)),
          ),
        ),
      );
      const tags = KvKey<List<String>>('tags', defaultValue: <String>[]);
      const metadata = KvKey<Map<String, String>>.required('metadata');

      await kv.write(tags, <String>['a', 'b']);
      await kv.write(metadata, <String, String>{'role': 'admin'});

      expect(await kv.read(tags), <String>['a', 'b']);
      expect(await kv.read(tags), isA<List<String>>());
      expect(await kv.read(metadata), isA<Map<String, String>>());
    });
  });

  group('KeyValue.read between contains and read', () {
    const theme = KvKey<String>('theme', defaultValue: 'dark');

    test('a key removed after the presence check resolves to its default', () async {
      final kv = KeyValue(_VanishingKvAdapter(stillPresentAfterRead: false));

      expect(await kv.read(theme), 'dark');
    });

    test('a present key that reads null is still a contract violation', () async {
      final kv = KeyValue(_VanishingKvAdapter(stillPresentAfterRead: true));

      await expectLater(kv.read(theme), throwsA(isA<TypeKvException>()));
    });
  });
}
