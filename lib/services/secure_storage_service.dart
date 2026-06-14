import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores encryption keys and other secrets outside SharedPreferences.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String _masterKeyKey = 'borascan_master_key_v1';

  Future<List<int>> getOrCreateMasterKey() async {
    final existing = await _storage.read(key: _masterKeyKey);
    if (existing != null && existing.isNotEmpty) {
      return base64Decode(existing);
    }
    final random = Random.secure();
    final key = List<int>.generate(32, (_) => random.nextInt(256));
    await _storage.write(key: _masterKeyKey, value: base64Encode(key));
    return key;
  }

  Future<void> deleteMasterKey() async {
    await _storage.delete(key: _masterKeyKey);
  }
}
