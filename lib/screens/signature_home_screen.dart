import 'dart:io';
import 'package:borascan/models/scanned_document.dart';
import 'package:borascan/screens/saved_signatures_screen.dart';
import 'package:borascan/screens/signature_draw_screen.dart';
import 'package:borascan/services/image_service.dart';
import 'package:borascan/services/pdf_service.dart';
import 'package:borascan/services/signature_service.dart';
import 'package:borascan/services/storage_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/utils/signature_flow.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class SignatureHomeScreen extends StatelessWidget {
  const SignatureHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Signature')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _OptionCard(
            icon: Icons.draw_outlined,
            title: 'Draw New Signature',
            subtitle: 'Create a signature on a white canvas',
            onTap: () => _drawNew(context),
          ),
          _OptionCard(
            icon: Icons.photo_library_outlined,
            title: 'Import Signature from Gallery',
            subtitle: 'Use an existing signature image',
            onTap: () => _importFromGallery(context),
          ),
          _OptionCard(
            icon: Icons.bookmark_outline,
            title: 'Saved Signatures',
            subtitle: 'View, preview, and manage saved signatures',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SavedSignaturesScreen()),
            ),
          ),
          _OptionCard(
            icon: Icons.description_outlined,
            title: 'Add Signature to Document',
            subtitle: 'Place a signature on a scanned BoraScan document',
            onTap: () => _addToDocument(context),
          ),
        ],
      ),
    );
  }

  Future<void> _drawNew(BuildContext context) async {
    final result = await Navigator.push<SignatureDrawResult?>(
      context,
      MaterialPageRoute(builder: (_) => const SignatureDrawScreen()),
    );
    if (!context.mounted || result == null) return;
    if (result.saveToLibrary && result.pngBytes.isNotEmpty) {
      final service = SignatureService();
      final saved = await service.saveSignature(result.pngBytes);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved != null
                ? 'Signature saved.'
                : 'Unable to save signature.',
          ),
        ),
      );
    }
  }

  Future<void> _importFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (!context.mounted || file == null) return;

    try {
      final bytes = await File(file.path).readAsBytes();
      if (!context.mounted) return;
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Save signature?'),
          content: const Text('Save this image as a reusable signature?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (save != true || !context.mounted) return;
      final service = SignatureService();
      final saved = await service.saveSignature(bytes);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved != null
                ? 'Signature imported and saved.'
                : 'Unable to save signature.',
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load signature.')),
      );
    }
  }

  Future<void> _addToDocument(BuildContext context) async {
    final storage = StorageService();
    final docs = await storage.getDocuments();
    if (!context.mounted) return;

    if (docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No documents available. Scan a document first.'),
        ),
      );
      return;
    }

    final doc = await showModalBottomSheet<ScannedDocument>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Select document',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final item = docs[index];
                  return ListTile(
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text(item.name),
                    subtitle: Text('${item.pageCount} page(s)'),
                    onTap: () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted || doc == null) return;

    if (!doc.hasPageImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Signature placement is available for BoraScan scanned documents with page images. Please scan a new document or keep page data.',
          ),
        ),
      );
      return;
    }

    final pageIndex = await _pickPage(context, doc.pageImagePaths.length);
    if (!context.mounted || pageIndex == null) return;

    final pagePath = doc.pageImagePaths[pageIndex];
    final overlays = await runSignatureFlow(
      context: context,
      pageImagePath: pagePath,
      pageIndex: pageIndex,
    );

    if (!context.mounted || overlays == null) return;

    try {
      final pdfService = PdfService(
        storageService: storage,
        imageService: ImageService(),
      );
      final updated = await pdfService.regenerateFromPageImages(
        document: doc,
        overlays: overlays,
      );
      final docs = await storage.getDocuments();
      final idx = docs.indexWhere((d) => d.id == doc.id);
      if (idx >= 0) {
        docs[idx] = updated;
        await storage.saveDocuments(docs);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Signed PDF updated (page ${pageIndex + 1}).',
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update signed PDF.')),
      );
    }
  }

  Future<int?> _pickPage(BuildContext context, int pageCount) async {
    if (pageCount == 1) return 0;
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(pageCount, (index) {
            return ListTile(
              title: Text('Page ${index + 1}'),
              onTap: () => Navigator.pop(context, index),
            );
          }),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.primary, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
