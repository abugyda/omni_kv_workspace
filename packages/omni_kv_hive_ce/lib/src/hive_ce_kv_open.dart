import 'dart:async';

import 'package:hive_ce/hive.dart';
import 'package:omni_kv/omni_kv.dart';

import 'hive_ce_kv_adapter.dart';
import 'hive_ce_kv_codec.dart';

const bool _isWeb = bool.fromEnvironment('dart.library.js_interop');

/// Cross-platform opener for Hive CE-backed [KeyValue] stores.
abstract final class HiveCeKv {
  /// Opens a Hive CE-backed [KeyValue] store.
  ///
  /// * In browser runtimes (`dart.library.js_interop`), Hive CE opens IndexedDB
  ///   directly without requiring filesystem initialization.
  /// * On native/VM runtimes, supply [initialize] (for example `Hive.init(path)`
  ///   or `Hive.initFlutter()`). When [initialize] is omitted on a non-web VM
  ///   (such as Jaspr SSR), an isolated in-memory store is returned so server
  ///   renders never touch disk or share state across requests.
  /// * When [fallbackToMemory] is `true` and opening Hive fails (for example when
  ///   browser storage is blocked), an in-memory store is returned instead.
  static Future<KeyValue<FullKvAdapter<dynamic>>> open({
    String boxName = 'preferences',
    String? prefix,
    FutureOr<void> Function()? initialize,
    bool fallbackToMemory = true,
  }) async {
    if (!_isWeb && initialize == null) {
      return KeyValue(MemoryKvAdapter());
    }
    try {
      if (initialize != null) await initialize();
      final box = await Hive.openBox<Object?>(boxName);
      return KeyValue(
        HiveCeKvAdapter(
          box,
          codec: HiveCeKvCodec(prefix: prefix),
        ),
      );
    } on Object {
      if (!fallbackToMemory) rethrow;
      return KeyValue(MemoryKvAdapter());
    }
  }
}
