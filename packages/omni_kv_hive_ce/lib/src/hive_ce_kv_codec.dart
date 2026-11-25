import 'package:omni_kv/omni_kv.dart';

/// Key/value codec used by `HiveCeKvAdapter`.
final class HiveCeKvCodec implements KvCodec {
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
      throw ArgumentError.value(
        storageKey,
        'storageKey',
        'Hive CE keys managed by OmniKV must be strings.',
      );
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
  Object? encode(Object? value) => value;

  /// Hive hands back the instance that was written while a box stays open,
  /// but reads maps from disk as `Map<dynamic, dynamic>`. Restore string-keyed
  /// maps (at any depth) to `Map<String, dynamic>` so a value has the same
  /// shape before and after the box is reopened.
  @override
  Object? decode(Object? value) => _restoreMaps(value);

  static Object? _restoreMaps(Object? value) {
    if (value is Map) {
      if (value.keys.any((key) => key is! String)) return value;

      var changed = value is! Map<String, dynamic>;
      final restored = <String, dynamic>{};
      for (final entry in value.entries) {
        final item = _restoreMaps(entry.value);
        changed = changed || !identical(item, entry.value);
        restored[entry.key as String] = item;
      }
      return changed ? restored : value;
    }

    // Primitive lists (including typed data) cannot contain maps.
    if (value is List && value is! List<String> && value is! List<num> && value is! List<bool>) {
      var changed = false;
      final restored = <dynamic>[];
      for (final element in value) {
        final item = _restoreMaps(element);
        changed = changed || !identical(item, element);
        restored.add(item);
      }
      return changed ? restored : value;
    }

    return value;
  }
}
