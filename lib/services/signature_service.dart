import 'dart:convert';

import 'dart:io';

import 'dart:typed_data';



import 'package:borascan/models/saved_signature.dart';

import 'package:borascan/services/encryption_service.dart';

import 'package:borascan/services/security_service.dart';

import 'package:path_provider/path_provider.dart';

import 'package:uuid/uuid.dart';



class SignatureService {

  SignatureService({

    Uuid? uuid,

    EncryptionService? encryptionService,

    SecurityService? securityService,

  }) : _uuid = uuid ?? const Uuid(),

       _encryption = encryptionService ?? EncryptionService(),

       _security = securityService ?? SecurityService.instance;



  final Uuid _uuid;

  final EncryptionService _encryption;

  final SecurityService _security;

  static const String _indexFileName = 'index.json';



  Future<Directory> get signaturesDir async {

    final root = await getApplicationDocumentsDirectory();

    final dir = Directory('${root.path}/BoraScan/signatures');

    if (!await dir.exists()) {

      await dir.create(recursive: true);

    }

    return dir;

  }



  Future<File> _indexFile() async {

    final dir = await signaturesDir;

    final file = File('${dir.path}/$_indexFileName');

    if (!await file.exists()) {

      await file.writeAsString(jsonEncode(<Map<String, dynamic>>[]));

    }

    return file;

  }



  Future<List<SavedSignature>> getSavedSignatures() => loadSavedSignatures();



  Future<List<SavedSignature>> loadSavedSignatures() async {

    final file = await _indexFile();

    final raw = await file.readAsString();

    final list = jsonDecode(raw) as List<dynamic>;

    return list

        .map((e) => _fromJson(e as Map<String, dynamic>))

        .where((s) => File(s.effectiveStoragePath).existsSync())

        .toList()

      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  }



  Future<SavedSignature?> saveSignature(

    Uint8List pngBytes, {

    String? label,

  }) async {

    if (pngBytes.isEmpty) return null;

    final dir = await signaturesDir;

    final id = _uuid.v4();

    final encrypt = _security.encryptSignatures;



    late final String path;

    late final bool isEncrypted;

    late final String encryptedPath;



    if (encrypt) {

      try {

        final encryptedBytes = await _encryption.encryptBytes(pngBytes);

        path = '${dir.path}/$id.borasign';

        encryptedPath = path;

        isEncrypted = true;

        await File(path).writeAsBytes(encryptedBytes, flush: true);

      } catch (_) {

        return null;

      }

    } else {

      path = '${dir.path}/$id.png';

      encryptedPath = '';

      isEncrypted = false;

      await File(path).writeAsBytes(pngBytes, flush: true);

    }



    final entry = SavedSignature(

      id: id,

      filePath: path,

      createdAt: DateTime.now(),

      label: label,

      isEncrypted: isEncrypted,

      encryptedPath: encryptedPath,

    );



    final all = await loadSavedSignatures();

    all.insert(0, entry);

    await _persistIndex(all);

    return entry;

  }



  Future<Uint8List?> loadSignature(String path) => loadSignatureBytes(path);



  Future<void> deleteSignature(String id) => deleteSavedSignature(id);



  Future<void> deleteSavedSignature(String id) async {

    final all = await loadSavedSignatures();

    final target = all.where((s) => s.id == id).firstOrNull;

    if (target != null) {

      final file = File(target.effectiveStoragePath);

      if (await file.exists()) {

        await file.delete();

      }

    }

    all.removeWhere((s) => s.id == id);

    await _persistIndex(all);

  }



  Future<Uint8List?> loadSignatureBytes(String filePath) async {

    return loadSignatureFromSaved(

      SavedSignature(

        id: '',

        filePath: filePath,

        createdAt: DateTime.now(),

        isEncrypted: filePath.endsWith('.borasign'),

        encryptedPath: filePath.endsWith('.borasign') ? filePath : '',

      ),

    );

  }



  Future<Uint8List?> loadSignatureFromSaved(SavedSignature signature) async {

    final file = File(signature.effectiveStoragePath);

    if (!await file.exists()) return null;

    final bytes = await file.readAsBytes();

    if (!signature.isEncrypted) return bytes;

    try {

      return await _encryption.decryptBytes(bytes);

    } on EncryptionException {

      return null;

    } catch (_) {

      return null;

    }

  }



  Future<void> _persistIndex(List<SavedSignature> items) async {

    final file = await _indexFile();

    final payload = items

        .map(

          (s) => {

            'id': s.id,

            'filePath': s.filePath,

            'createdAt': s.createdAt.toIso8601String(),

            'label': s.label,

            'isEncrypted': s.isEncrypted,

            'encryptedPath': s.encryptedPath,

          },

        )

        .toList();

    await file.writeAsString(jsonEncode(payload));

  }



  SavedSignature _fromJson(Map<String, dynamic> json) {

    final filePath = json['filePath'] as String;

    final isEncrypted = json['isEncrypted'] as bool? ??

        filePath.endsWith('.borasign');

    return SavedSignature(

      id: json['id'] as String,

      filePath: filePath,

      createdAt: DateTime.parse(json['createdAt'] as String),

      label: json['label'] as String?,

      isEncrypted: isEncrypted,

      encryptedPath: json['encryptedPath'] as String? ??

          (isEncrypted ? filePath : ''),

    );

  }

}

