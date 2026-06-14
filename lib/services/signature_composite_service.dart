import 'dart:math' as math;

import 'package:borascan/models/signature_overlay.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class SignatureCompositeService {
  Future<Uint8List> compositePage({
    required Uint8List pageBytes,
    required List<SignatureOverlay> overlays,
    required int pageIndex,
  }) {
    return compute(
      _compositeWorker,
      _CompositeArgs(
        pageBytes: pageBytes,
        overlays: overlays,
        pageIndex: pageIndex,
      ),
    );
  }
}

class _CompositeArgs {
  const _CompositeArgs({
    required this.pageBytes,
    required this.overlays,
    required this.pageIndex,
  });

  final Uint8List pageBytes;
  final List<SignatureOverlay> overlays;
  final int pageIndex;
}

Uint8List _compositeWorker(_CompositeArgs args) {
  final decoded = img.decodeImage(args.pageBytes);
  if (decoded == null) {
    throw Exception('Unable to decode page image for signature compositing.');
  }
  final base = img.bakeOrientation(decoded);
  final applicable = args.overlays.where((overlay) {
    return overlay.pageIndex == args.pageIndex || overlay.applyToAllPages;
  });

  for (final overlay in applicable) {
    final stamp = img.decodeImage(overlay.signatureBytes);
    if (stamp == null) continue;

    final targetW = (base.width * overlay.width).round().clamp(1, base.width);
    final targetH = (base.height * overlay.height).round().clamp(1, base.height);
    var resized = img.copyResize(
      stamp,
      width: targetW,
      height: targetH,
      interpolation: img.Interpolation.cubic,
    );
    if (overlay.rotation.abs() > 0.001) {
      resized = img.copyRotate(
        resized,
        angle: overlay.rotation * 180 / math.pi,
      );
    }

    final left = (base.width * overlay.x).round().clamp(0, base.width - 1);
    final top = (base.height * overlay.y).round().clamp(0, base.height - 1);
    img.compositeImage(
      base,
      resized,
      dstX: left,
      dstY: top,
      blend: img.BlendMode.alpha,
    );
  }

  return Uint8List.fromList(img.encodeJpg(base, quality: 95));
}
