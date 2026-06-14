import 'dart:io';
import 'dart:typed_data';

import 'package:borascan/models/saved_signature.dart';
import 'package:borascan/models/signature_overlay.dart';
import 'package:borascan/screens/signature_draw_screen.dart';
import 'package:borascan/screens/signature_placement_screen.dart';
import 'package:borascan/services/signature_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/widgets/signature_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

enum SignatureSource { draw, import, saved }

Future<List<SignatureOverlay>?> runSignatureFlow({
  required BuildContext context,
  required String pageImagePath,
  required int pageIndex,
  List<SignatureOverlay> existing = const [],
}) async {
  final source = await showModalBottomSheet<SignatureSource>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add Signature',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            _SignatureOptionTile(
              icon: Icons.draw_outlined,
              label: 'Draw Signature',
              onTap: () => Navigator.pop(context, SignatureSource.draw),
            ),
            _SignatureOptionTile(
              icon: Icons.photo_library_outlined,
              label: 'Import Signature',
              onTap: () => Navigator.pop(context, SignatureSource.import),
            ),
            _SignatureOptionTile(
              icon: Icons.bookmark_outline,
              label: 'Use Saved Signature',
              onTap: () => Navigator.pop(context, SignatureSource.saved),
            ),
          ],
        ),
      ),
    ),
  );
  if (!context.mounted || source == null) return null;

  final signatureService = SignatureService();
  Uint8List? signatureBytes;

  if (source == SignatureSource.draw) {
    final drawResult = await Navigator.push<SignatureDrawResult?>(
      context,
      MaterialPageRoute(builder: (_) => const SignatureDrawScreen()),
    );
    if (!context.mounted || drawResult == null) return null;
    signatureBytes = drawResult.pngBytes;
    if (drawResult.saveToLibrary && signatureBytes.isNotEmpty) {
      final saved = await signatureService.saveSignature(signatureBytes);
      if (!context.mounted) return null;
      if (saved == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to save signature.')),
        );
      }
    }
  } else if (source == SignatureSource.import) {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (!context.mounted || file == null) return null;
    try {
      signatureBytes = await File(file.path).readAsBytes();
    } catch (_) {
      if (!context.mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load signature.')),
      );
      return null;
    }
  } else if (source == SignatureSource.saved) {
    final saved = await _pickSavedSignature(context, signatureService);
    if (!context.mounted || saved == null) return null;
    signatureBytes = await signatureService.loadSignatureFromSaved(saved);
    if (!context.mounted) return null;
    if (signatureBytes == null || signatureBytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load signature.')),
      );
      return null;
    }
  }

  if (!context.mounted || signatureBytes == null || signatureBytes.isEmpty) {
    return null;
  }

  final placement = await Navigator.push<SignaturePlacementResult?>(
    context,
    MaterialPageRoute(
      builder: (_) => SignaturePlacementScreen(
        pageImagePath: pageImagePath,
        signatureBytes: signatureBytes!,
        pageIndex: pageIndex,
        existingSignatures: existing,
      ),
    ),
  );
  if (!context.mounted || placement == null) return null;
  return placement.overlays;
}

Future<SavedSignature?> _pickSavedSignature(
  BuildContext context,
  SignatureService service,
) async {
  final items = await service.loadSavedSignatures();
  if (!context.mounted) return null;
  if (items.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No saved signatures yet.')),
    );
    return null;
  }

  return showModalBottomSheet<SavedSignature>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final maxHeight = MediaQuery.sizeOf(context).height * 0.55;
      return SafeArea(
        child: SizedBox(
          height: maxHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Saved Signatures',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 56,
                          height: 40,
                          child: SignatureThumbnail(signature: item),
                        ),
                      ),
                      title: Text(item.label ?? 'Signature'),
                      subtitle: Text(
                        '${item.createdAt.day}/${item.createdAt.month}/${item.createdAt.year}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => Navigator.pop(context, item),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await service.deleteSavedSignature(item.id);
                          if (!context.mounted) return;
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Signature deleted.')),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _SignatureOptionTile extends StatelessWidget {
  const _SignatureOptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: const Color(0xFFE8F6F8),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
