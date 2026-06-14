import 'dart:io';

import 'package:borascan/models/scanned_document.dart';
import 'package:borascan/services/encryption_service.dart';
import 'package:borascan/services/storage_service.dart';
import 'package:borascan/services/temp_file_service.dart';

/// Opens, shares, and deletes documents with encryption support.
class DocumentAccessService {
  DocumentAccessService({
    EncryptionService? encryptionService,
    TempFileService? tempFileService,
    StorageService? storageService,
  })  : _encryption = encryptionService ?? EncryptionService(),
        _tempFiles = tempFileService ?? TempFileService.instance,
        _storage = storageService ?? StorageService();

  final EncryptionService _encryption;
  final TempFileService _tempFiles;
  final StorageService _storage;

  Future<String?> resolveOpenablePath(ScannedDocument document) async {
    if (!document.isEncrypted) {
      final file = File(document.effectiveStoragePath);
      if (!await file.exists()) return null;
      return file.path;
    }

    try {
      final encrypted = File(document.effectiveStoragePath);
      if (!await encrypted.exists()) return null;
      final tempPath = await _tempFiles.createDecryptedPdfPath(document.id);
      await _encryption.decryptFileToTemp(
        encryptedFile: encrypted,
        tempPath: tempPath,
      );
      return tempPath;
    } on EncryptionException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> cleanupAfterUse(ScannedDocument document, String? tempPath) async {
    if (!document.isEncrypted) return;
    await _tempFiles.deleteTempFile(tempPath);
    await _tempFiles.cleanupDecryptedForDocument(document.id);
  }

  Future<bool> deleteDocument(
    ScannedDocument document,
    List<ScannedDocument> allDocuments,
  ) async {
    try {
      final file = File(document.effectiveStoragePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}

    await _tempFiles.cleanupDecryptedForDocument(document.id);

    if (document.hasPageImages) {
      try {
        final pageDir = await _storage.pageImagesDir(document.id);
        if (await pageDir.exists()) {
          await pageDir.delete(recursive: true);
        }
      } catch (_) {}
    }

    allDocuments.removeWhere((d) => d.id == document.id);
    await _storage.saveDocuments(allDocuments);
    return true;
  }

  Future<ScannedDocument?> touchLastOpened(ScannedDocument document) async {
    final updated = document.copyWith(lastOpenedAt: DateTime.now());
    final docs = await _storage.getDocuments();
    final index = docs.indexWhere((d) => d.id == document.id);
    if (index >= 0) {
      docs[index] = updated;
      await _storage.saveDocuments(docs);
    }
    return updated;
  }
}
