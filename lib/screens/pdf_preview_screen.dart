import 'package:borascan/models/scanned_document.dart';

import 'package:borascan/services/document_access_service.dart';

import 'package:borascan/widgets/secure_screen_wrapper.dart';

import 'package:flutter/material.dart';

import 'package:open_filex/open_filex.dart';

import 'package:share_plus/share_plus.dart';



class PdfPreviewScreen extends StatefulWidget {

  const PdfPreviewScreen({

    required this.document,

    super.key,

  });



  final ScannedDocument document;



  @override

  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();

}



class _PdfPreviewScreenState extends State<PdfPreviewScreen> {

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



  @override

  Widget build(BuildContext context) {

    return SecureScreenWrapper(

      child: Scaffold(

        appBar: AppBar(title: const Text('PDF Ready')),

        body: Padding(

          padding: const EdgeInsets.all(20),

          child: Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              const Icon(Icons.check_circle, size: 70, color: Colors.green),

              const SizedBox(height: 12),

              Text(

                'Success! ${widget.document.name} was created.',

                style: Theme.of(context).textTheme.titleLarge,

              ),

              if (widget.document.isEncrypted) ...[

                const SizedBox(height: 8),

                Text(

                  'Saved as an encrypted document.',

                  style: TextStyle(color: Colors.grey.shade700),

                ),

              ],

              const SizedBox(height: 24),

              FilledButton(

                onPressed: _busy ? null : _open,

                child: const Text('Open PDF'),

              ),

              const SizedBox(height: 10),

              FilledButton.tonal(

                onPressed: _busy ? null : _share,

                child: const Text('Share PDF'),

              ),

              const Spacer(),

              SizedBox(

                width: double.infinity,

                child: OutlinedButton(

                  onPressed: () =>

                      Navigator.of(context).popUntil((r) => r.isFirst),

                  child: const Text('Return Home'),

                ),

              ),

            ],

          ),

        ),

      ),

    );

  }

}

