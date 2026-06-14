import 'dart:io';
import 'dart:typed_data';

import 'package:borascan/services/secure_storage_service.dart';
import 'package:cryptography/cryptography.dart';

/// AES-GCM encryption for documents and signatures.
class EncryptionService {
  EncryptionService({SecureStorageService? secureStorage})
      : _secureStorage = secureStorage ?? SecureStorageService();

  final SecureStorageService _secureStorage;
  static final AesGcm _algorithm = AesGcm.with256bits();

  static const List<int> _fileMagic = [0x42, 0x4F, 0x52, 0x41, 0x01]; // BORA\x01
  static const int _magicLength = 5;

  Future<SecretKey> _secretKey() async {
    final keyBytes = await _secureStorage.getOrCreateMasterKey();
    return SecretKey(keyBytes);
  }

  Future<Uint8List> encryptBytes(Uint8List plaintext) async {
    final secretKey = await _secretKey();
    final nonce = _algorithm.newNonce();
    final box = await _algorithm.encrypt(
      plaintext,
      secretKey: secretKey,
      nonce: nonce,
    );
    return _pack(nonce: nonce, box: box);
  }

  Future<Uint8List> decryptBytes(Uint8List encrypted) async {
    final unpacked = _unpack(encrypted);
    if (unpacked == null) {
      throw EncryptionException('Invalid encrypted file format.');
    }
    final secretKey = await _secretKey();
    try {
      return Uint8List.fromList(
        await _algorithm.decrypt(
          unpacked.box,
          secretKey: secretKey,
        ),
      );
    } catch (_) {
      throw EncryptionException('Decryption failed.');
    }
  }

  Future<void> encryptFile({
    required File source,
    required File destination,
  }) async {
    final bytes = await source.readAsBytes();
    final encrypted = await encryptBytes(bytes);
    await destination.writeAsBytes(encrypted, flush: true);
  }

  Future<Uint8List> decryptFileToMemory(File encryptedFile) async {
    final bytes = await encryptedFile.readAsBytes();
    return decryptBytes(bytes);
  }

  Future<File> decryptFileToTemp({
    required File encryptedFile,
    required String tempPath,
  }) async {
    final decrypted = await decryptFileToMemory(encryptedFile);
    final temp = File(tempPath);
    await temp.parent.create(recursive: true);
    await temp.writeAsBytes(decrypted, flush: true);
    return temp;
  }

  Uint8List _pack({required List<int> nonce, required SecretBox box}) {
    final builder = BytesBuilder(copy: false);
    builder.add(_fileMagic);
    builder.add(nonce);
    builder.add(box.cipherText);
    builder.add(box.mac.bytes);
    return builder.toBytes();
  }

  ({SecretBox box, List<int> nonce})? _unpack(Uint8List data) {
    if (data.length < _magicLength + 12 + 16) return null;
    for (var i = 0; i < _magicLength; i++) {
      if (data[i] != _fileMagic[i]) return null;
    }
    const nonceStart = _magicLength;
    const nonceLen = 12;
    const macLen = 16;
    final nonce = data.sublist(nonceStart, nonceStart + nonceLen);
    final cipherStart = nonceStart + nonceLen;
    final cipherEnd = data.length - macLen;
    if (cipherEnd < cipherStart) return null;
    final cipherText = data.sublist(cipherStart, cipherEnd);
    final mac = Mac(data.sublist(cipherEnd));
    return (
      nonce: nonce,
      box: SecretBox(cipherText, nonce: nonce, mac: mac),
    );
  }
}

class EncryptionException implements Exception {
  EncryptionException(this.message);
  final String message;

  @override
  String toString() => message;
}
