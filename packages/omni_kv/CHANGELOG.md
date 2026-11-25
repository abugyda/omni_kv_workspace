## Unreleased

- Fixed typed collections failing to read back: `KvKey` now rebuilds `List<String>`/`List<int>`/`List<double>`/`List<bool>` and `Map<String, ...>` values that a backend returned as `List<dynamic>` or `Map<dynamic, dynamic>` (SharedPreferences outside Android, secure storage, `EncryptedKvCodec`, Hive after reopening a box).
- Fixed `MemoryKvAdapter.watch` streams completing immediately, and never emitting, when they were obtained before a previous listener for the same key cancelled (for example a rebuilding `StreamBuilder`). This also applies to `CachedKvAdapter`.
- `CachedKvAdapter.clear()` now throws `UnsafeClearKvException` up front when the persistent codec is unscoped and `allowUnscoped` is not set. Previously the cache was emptied, the call reported success under write-behind, and the next read rehydrated the values.
- `CachedKvAdapter.close()` now always closes both adapters, even when a pending write-behind failure is rethrown.
- **Behavior change:** `LoggingKvAdapter` redacts stored values by default. Pass `logValues: true` to log them verbatim.
- `KvException.toString()` and the bundled converters no longer include the stored value in error text; the original exception is still available through `cause`.
- `KeyValue.read` returns the key's default instead of throwing `TypeKvException` when the key is removed between the presence check and the read.

## 0.2.0

- Made `KeyValue<TAdapter>` the canonical public facade and removed the old gateway typedef layer.
- Standardized public extension names on the `...Operations` convention.
- Kept operation availability compile-time gated by adapter contracts and added a negative analyzer probe for unsupported operations.
- Clarified capability profiles as descriptive adapter metadata.
- Removed unused collection-converter type parameters and standardized null semantics: writing `null` removes the key.
- Tightened `KvKey<T>` defaults so non-nullable keys cannot declare a null default.
- Added present-null contract validation through `TypeKvException`.
- Fixed `EncryptedKvCodec` to preserve encoded value types in a versioned envelope.
- Prevented corrupt marked ciphertext from silently using plaintext fallback.
- Fixed memory watch streams to emit logical decoded values.
- Fixed scoped Hive namespace watches so foreign keys are ignored.
- Serialized cached write-behind persistence and prevented pending removals/clears from rehydrating stale data.
- Migrated `omni_kv_shared_preferences` to `SharedPreferencesAsync`.
- Expanded reusable adapter conformance suites and wired them into official adapters.
- Added `docs.abugyda.com/omni-kv` documentation metadata, complete Markdown guides, API inventory, and docs checks.
- Serialized Flutter package tests in Melos and added workspace cleanliness verification.

## 0.1.0

- Initial workspace preview.
