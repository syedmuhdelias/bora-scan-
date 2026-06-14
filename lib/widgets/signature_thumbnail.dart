import 'dart:typed_data';

import 'package:borascan/models/saved_signature.dart';
import 'package:borascan/services/signature_service.dart';
import 'package:flutter/material.dart';

class SignatureThumbnail extends StatelessWidget {
  const SignatureThumbnail({
    required this.signature,
    this.fit = BoxFit.contain,
    super.key,
  });

  final SavedSignature signature;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: SignatureService().loadSignatureFromSaved(signature),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) {
          return const Icon(Icons.broken_image_outlined);
        }
        return Image.memory(bytes, fit: fit, gaplessPlayback: true);
      },
    );
  }
}
