import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Manages temporary decrypted files and scan cache cleanup.
class TempFileService {
  TempFileService._();
  static final TempFileService instance = TempFileService._();

  static const String _decryptedDirName = 'borascan_decrypted';
  static const String _scanCacheDirName = 'borascan_scan_cache';

  final Map<String, String> _activeDecrypted = {};

  Future<Directory> get _decryptedDir async {
    final cache = await getTemporaryDirectory();
    final dir = Directory('${cache.path}/$_decryptedDirName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> get scanCacheDir async {
    final cache = await getTemporaryDirectory();
    final dir = Directory('${cache.path}/$_scanCacheDirName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> createDecryptedPdfPath(String documentId) async {
    final dir = await _decryptedDir;
    final path = '${dir.path}/doc_${documentId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    _activeDecrypted[documentId] = path;
    return path;
  }

  Future<void> deleteTempFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup failures.
    }
  }

  Future<void> cleanupDecryptedForDocument(String documentId) async {
    final path = _activeDecrypted.remove(documentId);
    await deleteTempFile(path);
  }

  Future<void> cleanupAllDecrypted() async {
    try {
      final dir = await _decryptedDir;
      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is File) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
    _activeDecrypted.clear();
  }

  Future<void> cleanupScanCacheIfSafe() async {
    try {
      final dir = await scanCacheDir;
      if (!await dir.exists()) return;
      await for (final entity in dir.list()) {
        if (entity is File) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> cleanupOnStartup() async {
    await cleanupAllDecrypted();
    await cleanupScanCacheIfSafe();
    try {
      final temp = await getTemporaryDirectory();
      await for (final entity in temp.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (name.startsWith('doc_') && name.endsWith('.pdf')) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> registerMlKitTempFiles(List<String> paths) async {
    for (final raw in paths) {
      await deleteTempFile(raw);
    }
  }
}
