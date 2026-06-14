import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:borascan/models/signature_overlay.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/widgets/secure_screen_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

class SignaturePlacementResult {
  const SignaturePlacementResult({required this.overlays});

  final List<SignatureOverlay> overlays;
}

class SignaturePlacementScreen extends StatefulWidget {
  const SignaturePlacementScreen({
    required this.pageImagePath,
    required this.signatureBytes,
    required this.pageIndex,
    this.existingSignatures = const [],
    super.key,
  });

  final String pageImagePath;
  final Uint8List signatureBytes;
  final int pageIndex;
  final List<SignatureOverlay> existingSignatures;

  @override
  State<SignaturePlacementScreen> createState() =>
      _SignaturePlacementScreenState();
}

class _SignaturePlacementScreenState extends State<SignaturePlacementScreen> {
  final GlobalKey _stackKey = GlobalKey();
  final Uuid _uuid = const Uuid();

  /// Center of signature in normalized image coordinates (0–1).
  Offset _centerNorm = const Offset(0.5, 0.78);
  double _widthFraction = 0.32;
  double _rotation = 0;
  double _aspectRatio = 2.5;

  Size? _imagePixelSize;
  Rect? _imageDisplayRect;

  double _baseScale = 1;
  double _gestureScale = 1;
  double _gestureRotation = 0;
  Offset _gestureOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _loadImageSize();
    _loadSignatureAspect();
  }

  void _loadSignatureAspect() {
    final decoded = img.decodeImage(widget.signatureBytes);
    if (decoded == null || decoded.height == 0) return;
    _aspectRatio = decoded.width / decoded.height;
  }

  Future<void> _loadImageSize() async {
    try {
      final provider = FileImage(File(widget.pageImagePath));
      final stream = provider.resolve(const ImageConfiguration());
      stream.addListener(
        ImageStreamListener((info, _) {
          if (!mounted) return;
          setState(() {
            _imagePixelSize = Size(
              info.image.width.toDouble(),
              info.image.height.toDouble(),
            );
          });
        }),
      );
    } catch (_) {}
  }

  void _updateImageRect() {
    final stackContext = _stackKey.currentContext;
    if (stackContext == null || _imagePixelSize == null) return;
    final stackBox = stackContext.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) return;

    final container = stackBox.size;
    final imageAspect = _imagePixelSize!.width / _imagePixelSize!.height;
    final containerAspect = container.width / container.height;

    double displayW;
    double displayH;
    if (imageAspect > containerAspect) {
      displayW = container.width;
      displayH = container.width / imageAspect;
    } else {
      displayH = container.height;
      displayW = container.height * imageAspect;
    }
    final left = (container.width - displayW) / 2;
    final top = (container.height - displayH) / 2;
    final rect = Rect.fromLTWH(left, top, displayW, displayH);
    if (_imageDisplayRect != rect) {
      setState(() => _imageDisplayRect = rect);
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    _baseScale = _widthFraction;
    _gestureScale = 1;
    _gestureRotation = 0;
    _gestureOffset = Offset.zero;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_imageDisplayRect == null) return;
    setState(() {
      _gestureScale = details.scale;
      _gestureRotation = details.rotation;
      final delta = details.focalPointDelta;
      final dx = delta.dx / _imageDisplayRect!.width;
      final dy = delta.dy / _imageDisplayRect!.height;
      _gestureOffset += Offset(dx, dy);
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    setState(() {
      _widthFraction = (_baseScale * _gestureScale).clamp(0.08, 0.75);
      _rotation += _gestureRotation;
      _centerNorm += _gestureOffset;
      _centerNorm = Offset(
        _centerNorm.dx.clamp(0.05, 0.95),
        _centerNorm.dy.clamp(0.05, 0.95),
      );
      _gestureScale = 1;
      _gestureRotation = 0;
      _gestureOffset = Offset.zero;
    });
  }

  SignatureOverlay _buildOverlay({required bool applyToAllPages}) {
    final heightFraction = _widthFraction / _aspectRatio;
    final left = (_centerNorm.dx - _widthFraction / 2).clamp(0.0, 1.0);
    final top = (_centerNorm.dy - heightFraction / 2).clamp(0.0, 1.0);

    return SignatureOverlay(
      id: _uuid.v4(),
      signatureBytes: widget.signatureBytes,
      x: left,
      y: top,
      width: _widthFraction,
      height: heightFraction,
      rotation: _rotation,
      pageIndex: widget.pageIndex,
      applyToAllPages: applyToAllPages,
    );
  }

  void _confirm({required bool applyToAllPages}) {
    final overlay = _buildOverlay(applyToAllPages: applyToAllPages);
    final kept = widget.existingSignatures.where((s) {
      if (applyToAllPages && s.applyToAllPages) return false;
      if (!applyToAllPages &&
          s.pageIndex == widget.pageIndex &&
          !s.applyToAllPages) {
        return false;
      }
      return true;
    }).toList();
    kept.add(overlay);
    Navigator.of(context).pop(
      SignaturePlacementResult(overlays: kept),
    );
  }

  void _delete() {
    Navigator.of(context).pop(
      SignaturePlacementResult(
        overlays: widget.existingSignatures
            .where((s) => s.pageIndex != widget.pageIndex)
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateImageRect());

    final displayRect = _imageDisplayRect;
    final activeWidthFraction = _widthFraction * _gestureScale;
    final activeRotation = _rotation + _gestureRotation;
    final activeCenter = _centerNorm + _gestureOffset;

    Widget? signatureWidget;
    if (displayRect != null) {
      final sigHeightFraction = activeWidthFraction / _aspectRatio;
      final sigW = displayRect.width * activeWidthFraction;
      final sigH = displayRect.height * sigHeightFraction;
      final centerX =
          displayRect.left + displayRect.width * activeCenter.dx;
      final centerY =
          displayRect.top + displayRect.height * activeCenter.dy;

      signatureWidget = Positioned(
        left: centerX - sigW / 2,
        top: centerY - sigH / 2,
        width: sigW,
        height: sigH,
        child: Transform.rotate(
          angle: activeRotation,
          child: GestureDetector(
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onScaleEnd: _onScaleEnd,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.7),
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Image.memory(
                widget.signatureBytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
          ),
        ),
      );
    }

    return SecureScreenWrapper(
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Place Signature'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (widget.existingSignatures.any(
            (s) => s.pageIndex == widget.pageIndex,
          ))
            IconButton(
              tooltip: 'Remove signatures on this page',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              'Drag and resize your signature',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFECEFF1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    key: _stackKey,
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(widget.pageImagePath),
                        fit: BoxFit.contain,
                        frameBuilder: (context, child, frame, wasSync) {
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => _updateImageRect(),
                          );
                          return child;
                        },
                      ),
                      ?signatureWidget,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.rotate_right, size: 18, color: AppColors.primary),
                Expanded(
                  child: Slider(
                    value: _rotation,
                    min: -math.pi,
                    max: math.pi,
                    onChanged: (value) => setState(() => _rotation = value),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: displayRect == null
                        ? null
                        : () => _confirm(applyToAllPages: false),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Apply to this page'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: displayRect == null
                        ? null
                        : () => _confirm(applyToAllPages: true),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Apply to all pages'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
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
