import '../utilities/kv_exception.dart';
import 'kv_converter.dart';

/// Strongly typed logical key used by the `KeyValue` facade.
///
/// OmniKV uses one null rule across all bundled adapters: writing `null`
/// removes the key. A missing nullable key may still resolve to a `null`
/// default when `T` itself is nullable.
class KvKey<T> {
  const new(
    this.id, {
    required T this.defaultValue,
    this.namespace,
    this.converter,
  }) : defaultBuilder = null,
       hasDefaultValue = true;

  const new builder(
    this.id, {
    required this.defaultBuilder,
    this.namespace,
    this.converter,
  }) : defaultValue = null,
       hasDefaultValue = true;

  const new required(
    this.id, {
    this.namespace,
    this.converter,
  }) : defaultValue = null,
       defaultBuilder = null,
       hasDefaultValue = false;

  final String id;
  final String? namespace;
  final T? defaultValue;
  final T Function()? defaultBuilder;
  final bool hasDefaultValue;
  final KvConverter<T?, Object?>? converter;

  /// Fully qualified logical key name, for example `app.launch_count`.
  String get name => namespace != null && namespace!.isNotEmpty ? '$namespace.$id' : id;

  /// Converts a typed value to the logical adapter value.
  Object? encode(T value) {
    if (value == null) return null;
    final converter = this.converter;
    return converter == null ? value : converter.encode(value);
  }

  /// Decodes a logical adapter value and applies missing-value semantics.
  T decode(Object? value, {required bool isPresent}) {
    if (!isPresent) {
      if (defaultBuilder != null) return defaultBuilder!();
      if (hasDefaultValue) return defaultValue as T;
      throw MissingValueKvException(name);
    }

    // Bundled adapters define a null write as removal. A present key yielding
    // null therefore indicates an adapter/codec contract violation rather than
    // a stored null value.
    if (value == null) {
      throw TypeKvException('Adapter returned null for present key "$name".');
    }

    try {
      final converter = this.converter;
      return converter == null ? _restoreCollectionType(value) : converter.decode(value) as T;
    } on KvException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        TypeKvException(
          'Failed to decode key "$name" as $T.',
          cause: error,
        ),
        stackTrace,
      );
    }
  }

  /// Casts a stored [value] to [T], rebuilding collection element types that
  /// the storage backend did not preserve.
  ///
  /// JSON and platform channels hand back `List<dynamic>` and
  /// `Map<String, dynamic>`, and Hive returns `Map<dynamic, dynamic>` once a
  /// box has been reopened. A `KvKey<List<String>>` therefore wrote
  /// successfully and then failed its read cast. More general targets are
  /// tested first because `List<String>` is also a `List<Object>`.
  T _restoreCollectionType(Object? value) {
    if (value is T) return value;

    if (value is List) {
      if (<Object>[] is T) return List<Object>.from(value) as T;
      if (<String>[] is T) return List<String>.from(value) as T;
      if (<num>[] is T) return List<num>.from(value) as T;
      if (<int>[] is T) return List<int>.from(value) as T;
      if (<double>[] is T) {
        return <double>[for (final item in value) (item as num).toDouble()] as T;
      }
      if (<bool>[] is T) return List<bool>.from(value) as T;
    } else if (value is Map) {
      if (<String, dynamic>{} is T) return Map<String, dynamic>.from(value) as T;
      if (<String, Object>{} is T) return Map<String, Object>.from(value) as T;
      if (<String, String>{} is T) return Map<String, String>.from(value) as T;
      if (<String, num>{} is T) return Map<String, num>.from(value) as T;
      if (<String, int>{} is T) return Map<String, int>.from(value) as T;
      if (<String, double>{} is T) {
        return <String, double>{
          for (final entry in value.entries) entry.key as String: (entry.value as num).toDouble(),
        } as T;
      }
      if (<String, bool>{} is T) return Map<String, bool>.from(value) as T;
    }

    return value as T;
  }

  @override
  String toString() => 'KvKey<$T>($name)';
}
