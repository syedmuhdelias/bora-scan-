import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:borascan/models/scanned_document.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _metadataFile = 'documents.json';
  static const String _hasSeenOnboardingKey = 'hasSeenOnboarding';

  Future<Directory> get _appDir async => getApplicationDocumentsDirectory();

  Future<Directory> get pdfDir async {
    final Directory root = await _appDir;
    final Directory dir = Directory('${root.path}/BoraScan');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _metadata() async {
    final Directory root = await _appDir;
    final File file = File('${root.path}/$_metadataFile');
    if (!await file.exists()) {
      await file.writeAsString(jsonEncode(<Map<String, dynamic>>[]));
    }
    return file;
  }

  Future<List<ScannedDocument>> getDocuments() async {
    final File file = await _metadata();
    final String raw = await file.readAsString();
    final List<dynamic> items = jsonDecode(raw) as List<dynamic>;
    final docs = items
        .map((e) => ScannedDocument.fromJson(e as Map<String, dynamic>))
        .toList();
    docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return docs;
  }

  Future<void> saveDocuments(List<ScannedDocument> docs) async {
    final File file = await _metadata();
    final payload = docs.map((e) => e.toJson()).toList();
    await file.writeAsString(jsonEncode(payload));
  }

  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasSeenOnboardingKey) ?? false;
  }

  Future<void> setHasSeenOnboarding(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasSeenOnboardingKey, value);
  }

  Future<Directory> pageImagesDir(String documentId) async {
    final root = await _appDir;
    final dir = Directory('${root.path}/BoraScan/pages/$documentId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<String>> persistPageImages({
    required String documentId,
    required List<String> sourcePaths,
  }) async {
    final dir = await pageImagesDir(documentId);
    final saved = <String>[];
    for (var i = 0; i < sourcePaths.length; i++) {
      final bytes = await _readImageBytes(sourcePaths[i]);
      if (bytes == null || bytes.isEmpty) continue;
      final target = File('${dir.path}/page_${i + 1}.jpg');
      await target.writeAsBytes(bytes);
      saved.add(target.path);
    }
    return saved;
  }

  Future<Uint8List?> _readImageBytes(String rawPathOrUri) async {
    final path = _normalizePath(rawPathOrUri);
    final file = File(path);
    if (await file.exists()) {
      return file.readAsBytes();
    }
    return null;
  }

  String _normalizePath(String rawPathOrUri) {
    if (rawPathOrUri.startsWith('/')) return rawPathOrUri;
    final uri = Uri.tryParse(rawPathOrUri);
    if (uri == null) return rawPathOrUri;
    if (uri.scheme == 'file') return uri.toFilePath();
    return rawPathOrUri;
  }
}
