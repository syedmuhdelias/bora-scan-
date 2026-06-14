import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

enum MlKitScanStatus {
  success,
  cancelled,
  unsupported,
  failed,
}

class MlKitScanResult {
  const MlKitScanResult({
    required this.status,
    this.pdfPath,
    this.imagePaths = const <String>[],
    this.pageCount = 0,
  });

  final MlKitScanStatus status;
  final String? pdfPath;
  final List<String> imagePaths;
  final int pageCount;
}

class MlKitScannerService {
  Future<MlKitScanResult> scanDocument() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: const {DocumentFormat.pdf, DocumentFormat.jpeg},
        mode: ScannerMode.full,
        pageLimit: 20,
        isGalleryImport: true,
      ),
    );

    try {
      final result = await scanner.scanDocument();
      final pdfUri = result.pdf?.uri;
      if (pdfUri == null || pdfUri.isEmpty) {
        return const MlKitScanResult(status: MlKitScanStatus.cancelled);
      }

      return MlKitScanResult(
        status: MlKitScanStatus.success,
        pdfPath: normalizePath(pdfUri),
        imagePaths: (result.images ?? const <String>[])
            .map(normalizePath)
            .where((p) => p.isNotEmpty)
            .toList(),
        pageCount: result.pdf?.pageCount ??
            ((result.images?.isNotEmpty ?? false) ? result.images!.length : 0),
      );
    } on PlatformException catch (error) {
      final code = error.code.toLowerCase();
      final message = (error.message ?? '').toLowerCase();
      if (code.contains('cancel') || message.contains('cancel')) {
        return const MlKitScanResult(status: MlKitScanStatus.cancelled);
      }
      if (code.contains('unavailable') ||
          code.contains('unsupported') ||
          message.contains('unsupported') ||
          message.contains('not supported') ||
          message.contains('play services')) {
        return const MlKitScanResult(status: MlKitScanStatus.unsupported);
      }
      return const MlKitScanResult(status: MlKitScanStatus.failed);
    } catch (_) {
      return const MlKitScanResult(status: MlKitScanStatus.failed);
    } finally {
      await scanner.close();
    }
  }

  String normalizePath(String rawPathOrUri) {
    if (rawPathOrUri.startsWith('/')) return rawPathOrUri;
    final uri = Uri.tryParse(rawPathOrUri);
    if (uri == null) return rawPathOrUri;
    if (uri.scheme == 'file') return uri.toFilePath();
    return rawPathOrUri;
  }
}
