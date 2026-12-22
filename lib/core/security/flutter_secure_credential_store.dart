import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'credential_store.dart';

class FlutterSecureCredentialStore implements CredentialStore {
  FlutterSecureCredentialStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _prefix = 'establissh.secret.';
  static const _legacyPrefixes = ['nexo.secret.'];

  @override
  Future<CredentialStoreAvailability> availability() async {
    try {
      await _storage.containsKey(key: '${_prefix}healthcheck');
      return CredentialStoreAvailability.available;
    } on PlatformException catch (error) {
      if (_isLockedError(error)) {
        return CredentialStoreAvailability.locked;
      }
      return CredentialStoreAvailability.unavailable;
    } catch (_) {
      return CredentialStoreAvailability.unavailable;
    }
  }

  @override
  Future<void> writeSecret({
    required String reference,
    required String secretValue,
  }) async {
    await _storage.write(key: _key(reference), value: secretValue);
  }

  @override
  Future<String?> readSecret(String reference) {
    return _readWithLegacyFallback(reference);
  }

  @override
  Future<bool> containsReference(String reference) async =>
      (await _storage.containsKey(key: _key(reference))) ||
      await Future.wait(
        _legacyPrefixes.map(
          (prefix) =>
              _storage.containsKey(key: _keyWithPrefix(prefix, reference)),
        ),
      ).then((values) => values.any((value) => value));

  @override
  Future<void> deleteSecret(String reference) async {
    await _storage.delete(key: _key(reference));
    for (final legacyPrefix in _legacyPrefixes) {
      await _storage.delete(key: _keyWithPrefix(legacyPrefix, reference));
    }
  }

  String _key(String reference) => '$_prefix$reference';
  String _keyWithPrefix(String prefix, String reference) => '$prefix$reference';

  Future<String?> _readWithLegacyFallback(String reference) async {
    final currentKey = _key(reference);
    final current = await _storage.read(key: currentKey);
    if (current != null) return current;

    for (final legacyPrefix in _legacyPrefixes) {
      final legacyKey = _keyWithPrefix(legacyPrefix, reference);
      final legacyValue = await _storage.read(key: legacyKey);
      if (legacyValue == null) continue;

      await _storage.write(key: currentKey, value: legacyValue);
      await _storage.delete(key: legacyKey);
      return legacyValue;
    }
    return null;
  }

  bool _isLockedError(PlatformException error) {
    final normalizedCode = (error.code).toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return normalizedCode.contains('locked') ||
        message.contains('locked') ||
        message.contains('user interaction is not allowed');
  }
}

class InMemoryCredentialStore implements CredentialStore {
  final Map<String, String> _secrets = {};
  CredentialStoreAvailability _availability =
      CredentialStoreAvailability.available;

  void setAvailability(CredentialStoreAvailability value) {
    _availability = value;
  }

  @override
  Future<CredentialStoreAvailability> availability() async => _availability;

  @override
  Future<void> writeSecret({
    required String reference,
    required String secretValue,
  }) async {
    _secrets[reference] = secretValue;
  }

  @override
  Future<String?> readSecret(String reference) async => _secrets[reference];

  @override
  Future<bool> containsReference(String reference) async =>
      _secrets.containsKey(reference);

  @override
  Future<void> deleteSecret(String reference) async {
    _secrets.remove(reference);
  }
}
