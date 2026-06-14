import 'package:borascan/models/scanned_document.dart';
import 'package:borascan/services/document_access_service.dart';
import 'package:borascan/utils/date_utils.dart';
import 'package:borascan/utils/file_utils.dart';
import 'package:borascan/widgets/secure_screen_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

class DocumentDetailsScreen extends StatefulWidget {
  const DocumentDetailsScreen({
    required this.document,
    required this.onDelete,
    required this.onRename,
    super.key,
  });

  final ScannedDocument document;
  final Future<void> Function() onDelete;
  final Future<void> Function() onRename;

  @override
  State<DocumentDetailsScreen> createState() => _DocumentDetailsScreenState();
}

class _DocumentDetailsScreenState extends State<DocumentDetailsScreen> {
  final DocumentAccessService _access = DocumentAccessService();
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    setState(() => _busy = true);
    String? tempPath;
    try {
      tempPath = await _access.resolveOpenablePath(widget.document);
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
    } finally {
      await _access.cleanupAfterUse(widget.document, tempPath);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    String? tempPath;
    try {
      tempPath = await _access.resolveOpenablePath(widget.document);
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
      await _access.cleanupAfterUse(widget.document, tempPath);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text(
          'Delete "${widget.document.name}" permanently? This cannot be undone.',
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
    await widget.onDelete();
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.document;
    return SecureScreenWrapper(
      child: Scaffold(
        appBar: AppBar(title: Text(doc.name)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Created'),
              subtitle: Text(formatDate(doc.createdAt)),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Pages'),
              subtitle: Text('${doc.pageCount}'),
            ),
            ListTile(
              leading: const Icon(Icons.sd_storage_outlined),
              title: const Text('Size'),
              subtitle: Text(formatFileSize(doc.fileSizeBytes)),
            ),
            if (doc.isEncrypted)
              const ListTile(
                leading: Icon(Icons.lock_outline),
                title: Text('Encrypted'),
                subtitle: Text('Stored as .borascan'),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _open,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _share,
              icon: const Icon(Icons.share_outlined),
              label: const Text('Share'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: widget.onRename,
              icon: const Icon(Icons.drive_file_rename_outline),
              label: const Text('Rename'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
            ),
          ],
        ),
      ),
    );
  }
}
