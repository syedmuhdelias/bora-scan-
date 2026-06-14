import 'dart:io';

import 'dart:typed_data';



import 'package:borascan/models/scanned_page.dart';

import 'package:borascan/models/signature_overlay.dart';

import 'package:borascan/screens/enhance_editor_screen.dart';

import 'package:borascan/screens/pdf_preview_screen.dart';

import 'package:borascan/services/image_service.dart';

import 'package:borascan/services/pdf_service.dart' show PdfService, PdfSecurityException;

import 'package:borascan/services/storage_service.dart';

import 'package:borascan/utils/constants.dart';

import 'package:borascan/utils/signature_flow.dart';

import 'package:borascan/widgets/page_thumbnail.dart';

import 'package:flutter/material.dart';

import 'package:path_provider/path_provider.dart';

import 'package:uuid/uuid.dart';



class PageReviewScreen extends StatefulWidget {

  const PageReviewScreen({

    required this.initialPages,

    required this.onAddFromCamera,

    required this.onAddFromGallery,

    super.key,

  });



  final List<ScannedPage> initialPages;

  final Future<ScannedPage?> Function() onAddFromCamera;

  final Future<List<ScannedPage>> Function() onAddFromGallery;



  @override

  State<PageReviewScreen> createState() => _PageReviewScreenState();

}



class _PageReviewScreenState extends State<PageReviewScreen> {

  late final List<ScannedPage> _pages = [...widget.initialPages];

  late final PdfService _pdfService = PdfService(

    storageService: StorageService(),

    imageService: ImageService(),

  );

  final ImageService _imageService = ImageService();

  final Uuid _uuid = const Uuid();

  bool _saving = false;



  List<SignatureOverlay> get _allSignatures =>

      _pages.expand((page) => page.signatures).toList();



  void _applySignatureOverlays(List<SignatureOverlay> overlays) {

    setState(() {

      for (var i = 0; i < _pages.length; i++) {

        _pages[i] = _pages[i].copyWith(

          signatures: overlays.where((s) => s.pageIndex == i).toList(),

        );

      }

    });

  }



  Future<int?> _pickPageForSignature() async {

    if (_pages.length == 1) return 0;

    return showModalBottomSheet<int>(

      context: context,

      showDragHandle: true,

      builder: (context) => SafeArea(

        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            const Padding(

              padding: EdgeInsets.all(16),

              child: Text(

                'Select page for signature',

                style: TextStyle(

                  fontWeight: FontWeight.w600,

                  color: AppColors.primary,

                ),

              ),

            ),

            ...List.generate(_pages.length, (index) {

              return ListTile(

                leading: CircleAvatar(

                  backgroundColor: const Color(0xFFE0F2F1),

                  child: Text('${index + 1}'),

                ),

                title: Text('Page ${index + 1}'),

                onTap: () => Navigator.pop(context, index),

              );

            }),

          ],

        ),

      ),

    );

  }



  Future<void> _addSignature({int? forPageIndex}) async {

    if (_pages.isEmpty) return;

    final pageIndex = forPageIndex ?? await _pickPageForSignature();

    if (!mounted || pageIndex == null) return;



    final overlays = await runSignatureFlow(

      context: context,

      pageImagePath: _pages[pageIndex].effectiveImagePath,

      pageIndex: pageIndex,

      existing: _allSignatures,

    );

    if (!mounted || overlays == null) return;

    _applySignatureOverlays(overlays);

  }



  Future<void> _enhancePage(int index) async {

    final page = _pages[index];

    Uint8List? hqBytes;

    try {

      hqBytes = await page.readOriginalHighQualityBytes();

      if (hqBytes == null || hqBytes.isEmpty) {

        hqBytes = await File(page.effectiveImagePath).readAsBytes();

      }

    } catch (_) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text('Unable to load page image.')),

      );

      return;

    }



    final quality = await _imageService.inspectImageQuality(hqBytes);

    final preview = await _imageService.preparePreviewImage(hqBytes);

    if (!mounted) return;



    final result = await Navigator.push<EnhanceEditorResult>(

      context,

      MaterialPageRoute(

        builder: (_) => EnhanceEditorScreen(

          previewImageBytes: preview,

          originalHighQualityBytes: hqBytes,

          title: 'Enhance Page ${index + 1}',

        ),

      ),

    );

    if (!mounted || result == null) return;



    final exportBytes = result.enhancedExportBytes;

    if (exportBytes == null || exportBytes.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text('Unable to save enhanced page.')),

      );

      return;

    }



    final previewFile = await _writeTemp(

      result.enhancedPreviewBytes ?? preview,

      suffix: '_preview',

    );

    if (!mounted) return;



    setState(() {

      _pages[index] = page.copyWith(

        imagePath: previewFile.path,

        enhancedImagePath: previewFile.path,

        originalImagePath: page.originalImagePath ?? page.imagePath,

        originalImageBytes: hqBytes,

        previewImageBytes: preview,

        enhancedPreviewBytes: result.enhancedPreviewBytes,

        enhancedExportBytes: exportBytes,

        originalWidth: quality.width,

        originalHeight: quality.height,

        isEnhanced: true,

        selectedPreset: result.preset,

        filterSettings: result.settings,

        filter: result.preset.name,

      );

    });

  }



  Future<File> _writeTemp(Uint8List bytes, {String suffix = ''}) async {

    final dir = await getTemporaryDirectory();

    final file = File('${dir.path}/${_uuid.v4()}$suffix.jpg');

    await file.writeAsBytes(bytes);

    return file;

  }



  Future<void> _createPdf() async {

    if (_pages.isEmpty) return;

    final controller = TextEditingController(

      text: 'BoraScan_${DateTime.now().millisecondsSinceEpoch}',

    );

    final name = await showDialog<String>(

      context: context,

      builder: (context) => AlertDialog(

        title: const Text('PDF name'),

        content: TextField(

          controller: controller,

          decoration: const InputDecoration(hintText: 'Enter name'),

        ),

        actions: [

          TextButton(

            onPressed: () => Navigator.pop(context),

            child: const Text('Cancel'),

          ),

          FilledButton(

            onPressed: () => Navigator.pop(context, controller.text.trim()),

            child: const Text('Generate'),

          ),

        ],

      ),

    );

    if (name == null || name.isEmpty) return;



    setState(() => _saving = true);

    try {

      final doc = await _pdfService.generate(name: name, pages: _pages);

      final storage = StorageService();

      final docs = await storage.getDocuments();

      docs.add(doc);

      await storage.saveDocuments(docs);

      if (!mounted) return;

      await Navigator.of(context).push(

        MaterialPageRoute(builder: (_) => PdfPreviewScreen(document: doc)),

      );

      if (mounted) Navigator.of(context).pop(true);

    } on PdfSecurityException catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        SnackBar(content: Text(e.message)),

      );

    } catch (_) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text('Failed to generate PDF.')),

      );

    } finally {

      if (mounted) setState(() => _saving = false);

    }

  }



  @override

  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(title: const Text('Review Pages')),

      body: ReorderableListView.builder(

        padding: const EdgeInsets.all(12),

        itemCount: _pages.length,

        onReorder: (oldIndex, newIndex) {

          setState(() {

            if (newIndex > oldIndex) newIndex -= 1;

            final item = _pages.removeAt(oldIndex);

            _pages.insert(newIndex, item);

          });

        },

        itemBuilder: (context, index) {

          return SizedBox(

            key: ValueKey('${_pages[index].id}_$index'),

            height: 200,

            child: PageThumbnail(

              page: _pages[index],

              index: index,

              onDelete: () => setState(() => _pages.removeAt(index)),

              onEnhance: () => _enhancePage(index),

              onSignature: () => _addSignature(forPageIndex: index),

            ),

          );

        },

      ),

      bottomNavigationBar: Padding(

        padding: const EdgeInsets.all(16),

        child: Column(

          mainAxisSize: MainAxisSize.min,

          children: [

            Wrap(

              spacing: 8,

              runSpacing: 8,

              alignment: WrapAlignment.center,

              children: [

                OutlinedButton.icon(

                  onPressed: () async {

                    final page = await widget.onAddFromCamera();

                    if (page != null) setState(() => _pages.add(page));

                  },

                  icon: const Icon(Icons.camera_alt_outlined),

                  label: const Text('Camera'),

                ),

                OutlinedButton.icon(

                  onPressed: () async {

                    final pages = await widget.onAddFromGallery();

                    if (pages.isNotEmpty) setState(() => _pages.addAll(pages));

                  },

                  icon: const Icon(Icons.photo_library_outlined),

                  label: const Text('Gallery'),

                ),

                OutlinedButton.icon(

                  onPressed: _pages.isEmpty ? null : () => _addSignature(),

                  icon: const Icon(Icons.draw_outlined),

                  label: const Text('Signature'),

                  style: OutlinedButton.styleFrom(

                    foregroundColor: AppColors.primary,

                    side: const BorderSide(color: AppColors.primary),

                  ),

                ),

              ],

            ),

            const SizedBox(height: 10),

            SizedBox(

              width: double.infinity,

              child: FilledButton(

                onPressed: _saving || _pages.isEmpty ? null : _createPdf,

                child: Text(_saving ? 'Generating...' : 'Generate PDF'),

              ),

            ),

          ],

        ),

      ),

    );

  }

}

