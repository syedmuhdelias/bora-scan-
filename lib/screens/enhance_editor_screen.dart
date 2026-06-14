import 'dart:async';
import 'dart:typed_data';

import 'package:borascan/models/filter_settings.dart';
import 'package:borascan/services/image_service.dart';
import 'package:borascan/utils/constants.dart';
import 'package:borascan/widgets/enhance_filter_bar.dart';
import 'package:borascan/widgets/secure_screen_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';

class EnhanceEditorResult {
  const EnhanceEditorResult({
    required this.preset,
    required this.settings,
    this.enhancedPreviewBytes,
    this.enhancedExportBytes,
  });

  final EnhancePreset preset;
  final FilterSettings settings;
  final Uint8List? enhancedPreviewBytes;
  final Uint8List? enhancedExportBytes;
}

class EnhanceEditorScreen extends StatefulWidget {
  const EnhanceEditorScreen({
    required this.previewImageBytes,
    this.originalHighQualityBytes,
    this.title = 'Enhance',
    super.key,
  });

  /// Low-res bytes for smooth UI preview.
  final Uint8List previewImageBytes;

  /// Full-resolution source for PDF export (falls back to preview if omitted).
  final Uint8List? originalHighQualityBytes;
  final String title;

  @override
  State<EnhanceEditorScreen> createState() => _EnhanceEditorScreenState();
}

class _EnhanceEditorScreenState extends State<EnhanceEditorScreen> {
  final ImageService _imageService = ImageService();

  late final Uint8List _originalPreviewBytes = widget.previewImageBytes;
  late final Uint8List _originalHQBytes =
      widget.originalHighQualityBytes ?? widget.previewImageBytes;

  EnhancePreset _preset = EnhancePreset.auto;
  FilterSettings _settings = FilterSettings.forPreset(EnhancePreset.auto);
  AdjustmentType _activeAdjustment = AdjustmentType.contrast;

  Uint8List? _enhancedPreviewBytes;
  bool _isProcessing = false;
  bool _comparing = false;

  Timer? _debounce;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _schedulePreview(immediate: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _schedulePreview({bool immediate = false}) {
    _debounce?.cancel();
    if (immediate) {
      _runPreview();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 320), _runPreview);
  }

  Future<void> _runPreview() async {
    final id = ++_requestId;
    if (!mounted) return;
    setState(() => _isProcessing = true);

    try {
      final bytes = await _imageService.applyEnhancementForPreview(
        previewBytes: _originalPreviewBytes,
        preset: _preset,
        settings: _settings,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        _enhancedPreviewBytes = bytes;
        _isProcessing = false;
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _enhancedPreviewBytes = _originalPreviewBytes;
        _isProcessing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to enhance image. Original image is used.',
            ),
          ),
        );
      }
    }
  }

  void _selectPreset(EnhancePreset preset) {
    setState(() {
      _preset = preset;
      _settings = FilterSettings.forPreset(preset);
    });
    _schedulePreview();
  }

  void _updateSlider(double value) {
    setState(() {
      _settings = updateAdjustment(_settings, _activeAdjustment, value);
    });
    _schedulePreview();
  }

  Future<void> _apply() async {
    if (_isProcessing || !mounted) return;
    setState(() => _isProcessing = true);
    try {
      final enhanced = await _imageService.applyEnhancementForExport(
        originalHighQualityBytes: _originalHQBytes,
        preset: _preset,
        settings: _settings,
      );
      final exportBytes = await _imageService.prepareExportImage(enhanced);
      if (!mounted) return;
      Navigator.pop(
        context,
        EnhanceEditorResult(
          preset: _preset,
          settings: _settings,
          enhancedPreviewBytes: _enhancedPreviewBytes ?? _originalPreviewBytes,
          enhancedExportBytes: exportBytes,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to apply enhancement.')),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayBytes = _comparing
        ? _originalPreviewBytes
        : (_enhancedPreviewBytes ?? _originalPreviewBytes);

    return SecureScreenWrapper(
      child: Scaffold(
        backgroundColor: const Color(0xFF1A1A1A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF1A1A1A),
          foregroundColor: Colors.white,
          title: Text(widget.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _isProcessing ? null : () => Navigator.pop(context),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PhotoView(
                      imageProvider: MemoryImage(displayBytes),
                      minScale: PhotoViewComputedScale.contained,
                      maxScale: PhotoViewComputedScale.covered * 3.5,
                      backgroundDecoration: const BoxDecoration(
                        color: Color(0xFF1A1A1A),
                      ),
                      gaplessPlayback: true,
                    ),
                  ),
                  if (_isProcessing)
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Color(0x44000000),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  if (_comparing)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            'Original',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            EnhanceFilterBar(
              selectedPreset: _preset,
              activeAdjustment: _activeAdjustment,
              settings: _settings,
              isProcessing: _isProcessing,
              comparing: _comparing,
              onPresetSelected: _selectPreset,
              onAdjustmentSelected: (t) =>
                  setState(() => _activeAdjustment = t),
              onSliderChanged: _updateSlider,
              onCompareToggle: () =>
                  setState(() => _comparing = !_comparing),
              onCancel: () => Navigator.pop(context),
              onApply: _apply,
            ),
          ],
        ),
      ),
    );
  }
}
