import 'dart:io';

import 'package:borascan/models/scanned_document.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/utils/date_utils.dart';
import 'package:borascan/utils/file_utils.dart';
import 'package:flutter/material.dart';

class DocumentCard extends StatelessWidget {
  const DocumentCard({
    required this.document,
    required this.onOpen,
    required this.onShare,
    required this.onDelete,
    required this.onRename,
    this.onDetails,
    super.key,
  });

  final ScannedDocument document;
  final VoidCallback onOpen;
  final VoidCallback onShare;
  final VoidCallback onDelete;
  final VoidCallback onRename;
  final VoidCallback? onDetails;

  String? get _firstPagePath {
    if (!document.hasPageImages) return null;
    final path = document.pageImagePaths.first;
    return File(path).existsSync() ? path : null;
  }

  @override
  Widget build(BuildContext context) {
    final thumbPath = _firstPagePath;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDetails,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (thumbPath != null)
            Stack(
              children: [
                SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: Image.file(
                    File(thumbPath),
                    fit: BoxFit.cover,
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        'Page 1',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Container(
              height: 72,
              color: const Color(0xFFE8F6F8),
              child: const Center(
                child: Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 40,
                  color: AppColors.primary,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.picture_as_pdf_outlined, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              document.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (document.isEncrypted)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.lock_outline,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'rename') onRename();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'rename', child: Text('Rename')),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(formatDate(document.createdAt)),
                const SizedBox(height: 4),
                Text(
                  '${document.pageCount} pages • ${formatFileSize(document.fileSizeBytes)}',
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: File(document.effectiveStoragePath)
                              .existsSync()
                          ? onOpen
                          : null,
                      child: const Text('Open'),
                    ),
                    OutlinedButton(
                      onPressed: onShare,
                      child: const Text('Share'),
                    ),
                    OutlinedButton(
                      onPressed: onDelete,
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
