import 'dart:io';

import 'dart:typed_data';



import 'package:borascan/models/scanned_document.dart';

import 'package:borascan/models/scanned_page.dart';

import 'package:borascan/models/signature_overlay.dart';

import 'package:borascan/services/encryption_service.dart';

import 'package:borascan/services/image_service.dart';

import 'package:borascan/services/security_service.dart';

import 'package:borascan/services/signature_composite_service.dart';

import 'package:borascan/services/storage_service.dart';

import 'package:pdf/pdf.dart';

import 'package:pdf/widgets.dart' as pw;

import 'package:uuid/uuid.dart';



class PdfService {

  PdfService({

    required StorageService storageService,

    required ImageService imageService,

    SignatureCompositeService? signatureCompositeService,

    EncryptionService? encryptionService,

    SecurityService? securityService,

  }) : _storageService = storageService,

       _imageService = imageService,

       _signatureComposite = signatureCompositeService ??

           SignatureCompositeService(),

       _encryption = encryptionService ?? EncryptionService(),

       _security = securityService ?? SecurityService.instance;



  final StorageService _storageService;

  final ImageService _imageService;

  final SignatureCompositeService _signatureComposite;

  final EncryptionService _encryption;

  final SecurityService _security;

  final Uuid _uuid = const Uuid();



  Future<ScannedDocument> generate({

    required String name,

    required List<ScannedPage> pages,

  }) async {

    final pdfBytes = await _buildPdfBytes(pages);

    final docId = _uuid.v4();

    final saved = await _persistPdf(

      documentId: docId,

      name: name,

      pdfBytes: pdfBytes,

    );



    final pagePaths = pages.map((p) => p.effectiveImagePath).toList();

    final savedPagePaths = await _storageService.persistPageImages(

      documentId: docId,

      sourcePaths: pagePaths,

    );



    return ScannedDocument(

      id: docId,

      name: name,

      filePath: saved.filePath,

      createdAt: DateTime.now(),

      pageCount: pages.length,

      fileSizeBytes: saved.fileSizeBytes,

      pageImagePaths: savedPagePaths,

      isEncrypted: saved.isEncrypted,

      storageType: saved.storageType,

      encryptedPath: saved.encryptedPath,

      originalExtension: saved.originalExtension,

    );

  }



  Future<Uint8List> _buildPdfBytes(List<ScannedPage> pages) async {

    final pdf = pw.Document();

    final allOverlays = _flattenOverlays(pages);



    for (var pageIndex = 0; pageIndex < pages.length; pageIndex++) {

      final page = pages[pageIndex];

      Uint8List bytes = await _resolvePagePdfBytes(page);

      final pageOverlays = _overlaysForPage(

        overlays: allOverlays,

        pageIndex: pageIndex,

      );

      if (pageOverlays.isNotEmpty) {

        bytes = await _signatureComposite.compositePage(

          pageBytes: bytes,

          overlays: pageOverlays,

          pageIndex: pageIndex,

        );

      }

      final Uint8List highQuality = await _imageService.prepareForPdf(bytes);

      final image = pw.MemoryImage(highQuality);

      pdf.addPage(

        pw.Page(

          pageFormat: PdfPageFormat.a4,

          margin: pw.EdgeInsets.zero,

          build: (context) {

            return pw.Container(

              alignment: pw.Alignment.center,

              color: PdfColors.white,

              child: pw.FittedBox(

                fit: pw.BoxFit.contain,

                child: pw.Image(image),

              ),

            );

          },

        ),

      );

    }



    return pdf.save();

  }

  Future<Uint8List> _resolvePagePdfBytes(ScannedPage page) async {
    if (page.enhancedExportBytes != null &&
        page.enhancedExportBytes!.isNotEmpty) {
      return page.enhancedExportBytes!;
    }

    final hq = await page.readOriginalHighQualityBytes();
    var source = hq;
    if (source == null || source.isEmpty) {
      source = await File(page.effectiveImagePath).readAsBytes();
    }

    if (page.isEnhanced &&
        page.selectedPreset != null &&
        page.filterSettings != null) {
      return _imageService.applyEnhancementForExport(
        originalHighQualityBytes: source,
        preset: page.selectedPreset!,
        settings: page.filterSettings!,
      );
    }

    return _imageService.prepareExportImage(source);
  }

  Future<_SavedPdfInfo> _persistPdf({

    required String documentId,

    required String name,

    required Uint8List pdfBytes,

    String? existingPath,

  }) async {

    final dir = await _storageService.pdfDir;

    final baseName = name.trim().replaceAll(' ', '_');

    final encrypt = _security.encryptDocuments;



    if (encrypt) {

      try {

        final encryptedBytes = await _encryption.encryptBytes(pdfBytes);

        final path = '${dir.path}/$baseName.borascan';

        final file = File(path);

        await file.writeAsBytes(encryptedBytes, flush: true);

        if (existingPath != null) {

          final old = File(existingPath);

          if (await old.exists() && old.path != path) {

            await old.delete();

          }

        }

        return _SavedPdfInfo(

          filePath: path,

          encryptedPath: path,

          fileSizeBytes: await file.length(),

          isEncrypted: true,

          storageType: 'borascan',

          originalExtension: 'pdf',

        );

      } catch (_) {

        throw PdfSecurityException(

          'Unable to secure this document. Please try again.',

        );

      }

    }



    final path = '${dir.path}/$baseName.pdf';

    final file = File(path);

    await file.writeAsBytes(pdfBytes, flush: true);

    if (existingPath != null) {

      final old = File(existingPath);

      if (await old.exists() && old.path != path) {

        await old.delete();

      }

    }

    return _SavedPdfInfo(

      filePath: path,

      encryptedPath: '',

      fileSizeBytes: await file.length(),

      isEncrypted: false,

      storageType: 'pdf',

      originalExtension: 'pdf',

    );

  }



  List<SignatureOverlay> _flattenOverlays(List<ScannedPage> pages) {

    return pages.expand((page) => page.signatures).toList();

  }



  List<SignatureOverlay> _overlaysForPage({

    required List<SignatureOverlay> overlays,

    required int pageIndex,

  }) {

    return overlays

        .where(

          (overlay) =>

              overlay.pageIndex == pageIndex || overlay.applyToAllPages,

        )

        .toList();

  }



  /// Rebuilds PDF from stored page images (optionally with signature overlays).

  Future<ScannedDocument> regenerateFromPageImages({

    required ScannedDocument document,

    List<SignatureOverlay> overlays = const [],

  }) async {

    if (!document.hasPageImages) {

      throw Exception('Document has no page images for regeneration.');

    }



    final pdf = pw.Document();

    for (var pageIndex = 0;

        pageIndex < document.pageImagePaths.length;

        pageIndex++) {

      final path = document.pageImagePaths[pageIndex];

      Uint8List bytes = await File(path).readAsBytes();

      final pageOverlays = _overlaysForPage(

        overlays: overlays,

        pageIndex: pageIndex,

      );

      if (pageOverlays.isNotEmpty) {

        bytes = await _signatureComposite.compositePage(

          pageBytes: bytes,

          overlays: pageOverlays,

          pageIndex: pageIndex,

        );

        await File(path).writeAsBytes(bytes);

      }

      final highQuality = await _imageService.prepareForPdf(bytes);

      final image = pw.MemoryImage(highQuality);

      pdf.addPage(

        pw.Page(

          pageFormat: PdfPageFormat.a4,

          margin: pw.EdgeInsets.zero,

          build: (context) {

            return pw.Container(

              alignment: pw.Alignment.center,

              color: PdfColors.white,

              child: pw.FittedBox(

                fit: pw.BoxFit.contain,

                child: pw.Image(image),

              ),

            );

          },

        ),

      );

    }



    final pdfBytes = await pdf.save();

    final saved = await _persistPdf(

      documentId: document.id,

      name: document.name,

      pdfBytes: pdfBytes,

      existingPath: document.effectiveStoragePath,

    );



    return document.copyWith(

      filePath: saved.filePath,

      encryptedPath: saved.encryptedPath,

      fileSizeBytes: saved.fileSizeBytes,

      isEncrypted: saved.isEncrypted,

      storageType: saved.storageType,

      originalExtension: saved.originalExtension,

      pageCount: document.pageImagePaths.length,

    );

  }



  /// Saves an external PDF (e.g. from ML Kit) with optional encryption.

  Future<ScannedDocument> saveExternalPdf({

    required String documentId,

    required String displayName,

    required String sourcePdfPath,

    required int pageCount,

    List<String> pageImagePaths = const [],

  }) async {

    final source = File(sourcePdfPath);

    if (!await source.exists()) {

      throw Exception('Scanned PDF source is missing.');

    }

    final pdfBytes = await source.readAsBytes();

    final saved = await _persistPdf(

      documentId: documentId,

      name: displayName,

      pdfBytes: pdfBytes,

    );



    var savedPagePaths = <String>[];

    if (pageImagePaths.isNotEmpty) {

      savedPagePaths = await _storageService.persistPageImages(

        documentId: documentId,

        sourcePaths: pageImagePaths,

      );

    }



    final pages = savedPagePaths.isNotEmpty

        ? savedPagePaths.length

        : (pageCount > 0 ? pageCount : 1);



    return ScannedDocument(

      id: documentId,

      name: displayName,

      filePath: saved.filePath,

      createdAt: DateTime.now(),

      pageCount: pages,

      fileSizeBytes: saved.fileSizeBytes,

      pageImagePaths: savedPagePaths,

      isEncrypted: saved.isEncrypted,

      storageType: saved.storageType,

      encryptedPath: saved.encryptedPath,

      originalExtension: saved.originalExtension,

    );

  }

}



class _SavedPdfInfo {

  const _SavedPdfInfo({

    required this.filePath,

    required this.encryptedPath,

    required this.fileSizeBytes,

    required this.isEncrypted,

    required this.storageType,

    required this.originalExtension,

  });



  final String filePath;

  final String encryptedPath;

  final int fileSizeBytes;

  final bool isEncrypted;

  final String storageType;

  final String originalExtension;

}



class PdfSecurityException implements Exception {

  PdfSecurityException(this.message);

  final String message;



  @override

  String toString() => message;

}

