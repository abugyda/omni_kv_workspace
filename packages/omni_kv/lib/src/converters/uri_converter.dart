import '../core/kv_converter.dart';

sealed class UriKvConverter implements KvConverter<Uri?, Object?> {
  const factory toString() = _UriStringConverter;
}

final class _UriStringConverter implements UriKvConverter {
  const new();

  @override
  String? encode(Uri? value) => value?.toString();

  @override
  Uri? decode(Object? value) => value == null ? null : Uri.parse(value as String);
}
