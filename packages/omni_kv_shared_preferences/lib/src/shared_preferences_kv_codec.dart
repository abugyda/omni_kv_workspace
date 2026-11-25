import 'package:omni_kv/omni_kv.dart';

/// Key/value codec used by `SharedPreferencesKvAdapter`.
final class SharedPreferencesKvCodec implements KvCodec {
  const new({this.prefix});

  final String? prefix;

  @override
  bool get isScoped => prefix != null && prefix!.isNotEmpty;

  @override
  String storageKey(String logicalKey) {
    final prefix = this.prefix;
    if (prefix == null || prefix.isEmpty) return logicalKey;
    return '$prefix$logicalKey';
  }

  @override
  String logicalKey(Object? storageKey) {
    if (storageKey is! String) {
      throw ArgumentError.value(storageKey, 'storageKey', 'SharedPreferences keys must be strings.');
    }

    final prefix = this.prefix;
    if (prefix == null || prefix.isEmpty || !storageKey.startsWith(prefix)) {
      return storageKey;
    }

    return storageKey.substring(prefix.length);
  }

  @override
  bool ownsKey(Object? storageKey) {
    final prefix = this.prefix;
    if (prefix == null || prefix.isEmpty) return true;
    return storageKey is String && storageKey.startsWith(prefix);
  }

  @override
  Object? encode(Object? value) {
    return switch (value) {
      String() => value,
      int() => value,
      double() => value,
      bool() => value,
      List<String>() => value,
      _ => throw UnsupportedValueKvException(
        'SharedPreferencesKvAdapter natively supports String, int, double, '
        'bool, and List<String>. To store a ${value.runtimeType}, use a '
        'converter on your KvKey.',
      ),
    };
  }

  /// String lists are the only collection SharedPreferences stores, but only
  /// the Android implementation returns them typed from `getAll`; the others
  /// return `List<Object?>`.
  @override
  Object? decode(Object? value) {
    if (value is List && value is! List<String>) return List<String>.from(value);
    return value;
  }
}
