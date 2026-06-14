import 'dart:io';
import 'dart:typed_data';

import 'package:borascan/models/scanned_document.dart';
import 'package:borascan/models/scanned_page.dart';
import 'package:borascan/screens/camera_screen.dart';
import 'package:borascan/screens/crop_screen.dart';
import 'package:borascan/screens/document_details_screen.dart';
import 'package:borascan/screens/enhance_screen.dart';
import 'package:borascan/screens/page_review_screen.dart';
import 'package:borascan/screens/scan_pages_preview_screen.dart';
import 'package:borascan/screens/settings_screen.dart';
import 'package:borascan/screens/signature_home_screen.dart';
import 'package:borascan/services/document_access_service.dart';
import 'package:borascan/services/image_service.dart';
import 'package:borascan/services/mlkit_scanner_service.dart';
import 'package:borascan/services/pdf_service.dart';
import 'package:borascan/services/permission_service.dart';
import 'package:borascan/services/storage_service.dart';
import 'package:borascan/services/temp_file_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/widgets/document_card.dart';
import 'package:borascan/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storage = StorageService();
  final PermissionService _permissionService = PermissionService();
  final MlKitScannerService _mlKitScanner = MlKitScannerService();
  final DocumentAccessService _documentAccess = DocumentAccessService();
  final PdfService _pdfService = PdfService(
    storageService: StorageService(),
    imageService: ImageService(),
  );
  final ImagePicker _picker = ImagePicker();
  final Uuid _uuid = const Uuid();
  List<ScannedDocument> _documents = [];
  bool _loading = true;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final docs = await _storage.getDocuments();
    if (!mounted) return;
    setState(() {
      _documents = docs;
      _loading = false;
    });
  }

  void _openSignature() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SignatureHomeScreen()),
    );
  }

  /// Primary scan: Google ML Kit Document Scanner (built into Android).
  Future<void> _scanDocument() async {
    await _scanWithGoogleDocumentScanner();
  }

  Future<void> _showManualScanOptions() async {
    final option = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                'Manual scan options',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.document_scanner_outlined),
              title: const Text('Google Document Scanner'),
              subtitle: const Text('Recommended — auto crop & PDF'),
              onTap: () => Navigator.pop(context, 'google'),
            ),
            ListTile(
              leading: const Icon(Icons.tune_outlined, color: AppColors.primary),
              title: const Text('Enhance & sign'),
              subtitle: const Text(
                'Camera or gallery → crop → sliders → signature',
              ),
              onTap: () => Navigator.pop(context, 'legacy'),
            ),
          ],
        ),
      ),
    );
    if (option == null || !mounted) return;
    if (option == 'google') {
      await _scanWithGoogleDocumentScanner();
    } else {
      await _scanWithLegacyFlow();
    }
  }

  Future<void> _scanWithLegacyFlow() async {
    final option = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
          ],
        ),
      ),
    );
    if (option == null) return;

    late final List<ScannedPage> initialPages;
    if (option == 'camera') {
      final page = await _startFromCamera();
      initialPages = page == null ? <ScannedPage>[] : <ScannedPage>[page];
    } else {
      initialPages = await _startFromGallery();
    }

    if (initialPages.isEmpty || !mounted) return;
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PageReviewScreen(
          initialPages: initialPages,
          onAddFromCamera: _startFromCamera,
          onAddFromGallery: _startFromGallery,
        ),
      ),
    );
    if (created == true) {
      await _load();
    }
  }

  Future<void> _scanWithGoogleDocumentScanner() async {
    if (_scanning || !mounted) return;
    setState(() => _scanning = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Opening Google Document Scanner...')),
    );

    try {
      final result = await _mlKitScanner.scanDocument();
      switch (result.status) {
        case MlKitScanStatus.cancelled:
          break;
        case MlKitScanStatus.unsupported:
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Google Document Scanner is not supported on this device. Try manual scan from the menu.',
              ),
            ),
          );
          break;
        case MlKitScanStatus.failed:
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to scan document. Please try again.'),
            ),
          );
          break;
        case MlKitScanStatus.success:
          final sourcePath = result.pdfPath;
          if (sourcePath == null || sourcePath.isEmpty) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Unable to scan document. Please try again.'),
              ),
            );
            break;
          }
          final doc = await _saveScannedPdf(
            sourcePdfPath: sourcePath,
            pageCount: result.pageCount,
            imagePaths: result.imagePaths,
          );
          await TempFileService.instance.registerMlKitTempFiles([
            sourcePath,
            ...result.imagePaths,
          ]);
          _documents.insert(0, doc);
          await _storage.saveDocuments(_documents);
          if (!mounted) return;
          setState(() {});

          if (doc.hasPageImages) {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => ScanPagesPreviewScreen(
                  pageImagePaths: doc.pageImagePaths,
                  documentName: doc.name,
                ),
              ),
            );
          } else if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Document saved successfully.')),
            );
          }
          break;
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to scan document. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _scanning = false);
      }
    }
  }

  Future<ScannedDocument> _saveScannedPdf({
    required String sourcePdfPath,
    required int pageCount,
    List<String> imagePaths = const [],
  }) async {
    final docId = _uuid.v4();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final displayName = 'BoraScan_$timestamp';
    return _pdfService.saveExternalPdf(
      documentId: docId,
      displayName: displayName,
      sourcePdfPath: sourcePdfPath,
      pageCount: pageCount,
      pageImagePaths: imagePaths,
    );
  }

  Future<ScannedPage?> _startFromCamera() async {
    final granted = await _permissionService.requestCamera();
    if (!granted || !mounted) return null;
    final path = await Navigator.push<String?>(
      context,
      MaterialPageRoute(builder: (_) => const CameraScreen()),
    );
    if (path == null) return null;
    return _processImagePath(path);
  }

  Future<List<ScannedPage>> _startFromGallery() async {
    final granted = await _permissionService.requestPhotos();
    if (!granted) return [];
    final files = await _picker.pickMultiImage(imageQuality: 98);
    final pages = <ScannedPage>[];
    for (final file in files) {
      final page = await _processImagePath(file.path);
      if (page != null) {
        pages.add(page);
      }
    }
    return pages;
  }

  Future<ScannedPage?> _processImagePath(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      if (!mounted) return null;
      final cropped = await Navigator.push<Uint8List?>(
        context,
        MaterialPageRoute(builder: (_) => CropScreen(imageBytes: bytes)),
      );

      if (!mounted || cropped == null || cropped.isEmpty) {
        if (mounted && cropped != null && cropped.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cropped image is empty. Please crop again.'),
            ),
          );
        }
        return null;
      }

      if (!mounted) return null;
      return Navigator.push<ScannedPage?>(
        context,
        MaterialPageRoute(builder: (_) => EnhanceScreen(imageBytes: cropped)),
      );
    } catch (_) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to process this image. Please try another photo.',
          ),
        ),
      );
      return null;
    }
  }

  Future<void> _rename(ScannedDocument doc) async {
    final controller = TextEditingController(text: doc.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename document'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    final safeName = _safeName(name);
    final newPath = await _renamePdfFile(
      oldPath: doc.effectiveStoragePath,
      newBaseName: safeName,
    );
    final index = _documents.indexWhere((d) => d.id == doc.id);
    if (index >= 0) {
      _documents[index] = doc.copyWith(
        name: safeName,
        filePath: newPath,
        encryptedPath: doc.isEncrypted ? newPath : doc.encryptedPath,
      );
    }
    await _storage.saveDocuments(_documents);
    setState(() {});
  }

  Future<String> _renamePdfFile({
    required String oldPath,
    required String newBaseName,
  }) async {
    final oldFile = File(oldPath);
    if (!await oldFile.exists()) return oldPath;
    final parent = oldFile.parent.path;
    final ext = oldPath.endsWith('.borascan') ? '.borascan' : '.pdf';
    var newPath = '$parent/$newBaseName$ext';
    var count = 1;
    while (await File(newPath).exists()) {
      newPath = '$parent/${newBaseName}_$count$ext';
      count++;
    }
    final moved = await oldFile.rename(newPath);
    return moved.path;
  }

  String _safeName(String input) {
    final normalized = input.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return normalized.isEmpty
        ? 'BoraScan_${DateTime.now().millisecondsSinceEpoch}'
        : normalized;
  }

  Future<void> _delete(ScannedDocument doc, {bool confirm = true}) async {
    if (confirm) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete document?'),
          content: Text(
            'Delete "${doc.name}" permanently? This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    await _documentAccess.deleteDocument(doc, _documents);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _openDocument(ScannedDocument doc) async {
    String? tempPath;
    try {
      tempPath = await _documentAccess.resolveOpenablePath(doc);
      if (!mounted) return;
      if (tempPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open encrypted document.'),
          ),
        );
        return;
      }
      await OpenFilex.open(tempPath);
      await _documentAccess.touchLastOpened(doc);
    } finally {
      await _documentAccess.cleanupAfterUse(doc, tempPath);
    }
  }

  Future<void> _shareDocument(ScannedDocument doc) async {
    String? tempPath;
    try {
      tempPath = await _documentAccess.resolveOpenablePath(doc);
      if (!mounted) return;
      if (tempPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open encrypted document.'),
          ),
        );
        return;
      }
      await SharePlus.instance.share(
        ShareParams(files: [XFile(tempPath)]),
      );
    } finally {
      await _documentAccess.cleanupAfterUse(doc, tempPath);
    }
  }

  void _openDocumentDetails(ScannedDocument doc) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocumentDetailsScreen(
          document: doc,
          onDelete: () => _delete(doc, confirm: false),
          onRename: () => _rename(doc),
        ),
      ),
    ).then((_) => _load());
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  Widget _quickActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionCard(
              icon: Icons.document_scanner_outlined,
              label: 'Scan Document',
              subtitle: 'Google Scanner',
              onTap: _scanning ? null : _scanDocument,
              onLongPress: _scanning ? null : _showManualScanOptions,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _QuickActionCard(
              icon: Icons.draw_outlined,
              label: 'Signature',
              onTap: _openSignature,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppConstants.appName),
            Text(AppConstants.tagline, style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Manual scan (camera / enhance)',
            onPressed: _scanning ? null : _showManualScanOptions,
            icon: const Icon(Icons.camera_alt_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _quickActions(),
                Expanded(
                  child: _documents.isEmpty
                      ? const EmptyState()
                      : ListView.builder(
                          itemCount: _documents.length,
                          itemBuilder: (context, index) {
                            final doc = _documents[index];
                            return DocumentCard(
                              document: doc,
                              onOpen: () => _openDocument(doc),
                              onShare: () => _shareDocument(doc),
                              onDelete: () => _delete(doc),
                              onRename: () => _rename(doc),
                              onDetails: () => _openDocumentDetails(doc),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: AppColors.primary.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.primary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
