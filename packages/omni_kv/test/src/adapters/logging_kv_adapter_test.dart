import 'package:omni_kv/omni_kv.dart';
import 'package:test/test.dart';

void main() {
  group('LoggingKvAdapter', () {
    late MemoryKvAdapter delegate;
    late List<String> lines;

    setUp(() {
      delegate = MemoryKvAdapter();
      lines = <String>[];
    });

    tearDown(() => delegate.close());

    test('redacts stored values by default', () async {
      final adapter = LoggingKvAdapter(delegate, logger: lines.add);

      await adapter.write('auth.token', 'super-secret');
      expect(await adapter.read('auth.token'), 'super-secret');
      await adapter.read('auth.missing');

      expect(lines, <String>[
        'OmniKV [WRITE] auth.token -> <redacted>',
        'OmniKV [READ] auth.token -> <redacted>',
        'OmniKV [READ] auth.missing -> null',
      ]);
      expect(lines.join('\n'), isNot(contains('super-secret')));
    });

    test('logs values verbatim when logValues is enabled', () async {
      final adapter = LoggingKvAdapter(delegate, logger: lines.add, logValues: true);

      await adapter.write('theme', 'dark');
      await adapter.read('theme');

      expect(lines, <String>[
        'OmniKV [WRITE] theme -> dark',
        'OmniKV [READ] theme -> dark',
      ]);
    });
  });

  group('KvException text', () {
    test('does not echo the stored value a converter failed to parse', () {
      const expiry = KvKey<DateTime>.required(
        'auth.expiry',
        converter: DateTimeKvConverter.toIsoString(),
      );

      Object? thrown;
      try {
        expiry.decode('secret-not-a-date', isPresent: true);
      } on TypeKvException catch (error) {
        thrown = error;
      }

      expect(thrown, isA<TypeKvException>());
      final exception = thrown! as TypeKvException;
      expect(exception.toString(), isNot(contains('secret-not-a-date')));
      expect(exception.toString(), contains('Caused by: FormatException'));
      // The original exception is still reachable for callers that want it.
      expect(exception.cause, isA<FormatException>());
    });

    test('converter type errors name the type, not the value', () {
      const duration = KvKey<Duration>.required(
        'session.ttl',
        converter: DurationKvConverter.toMilliseconds(),
      );

      expect(
        () => duration.decode(<String>['secret-token'], isPresent: true),
        throwsA(
          isA<TypeKvException>().having(
            (error) => error.toString(),
            'text',
            allOf(isNot(contains('secret-token')), contains('List<String>')),
          ),
        ),
      );
    });
  });
}
