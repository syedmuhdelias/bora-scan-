import 'dart:io';

import 'dart:typed_data';



import 'package:borascan/models/filter_settings.dart';

import 'package:borascan/models/signature_overlay.dart';

import 'package:uuid/uuid.dart';



class ScannedPage {

  ScannedPage({

    String? id,

    required this.imagePath,

    required this.filter,

    this.originalImagePath,

    this.enhancedImagePath,

    this.originalImageBytes,

    this.previewImageBytes,

    this.enhancedPreviewBytes,

    this.enhancedExportBytes,

    this.originalWidth = 0,

    this.originalHeight = 0,

    this.isEnhanced = false,

    this.selectedPreset,

    this.filterSettings,

    this.signatures = const [],

  }) : id = id ?? const Uuid().v4();



  final String id;

  final String imagePath;

  final String filter;

  final String? originalImagePath;

  final String? enhancedImagePath;

  final Uint8List? originalImageBytes;

  final Uint8List? previewImageBytes;

  final Uint8List? enhancedPreviewBytes;

  final Uint8List? enhancedExportBytes;

  final int originalWidth;

  final int originalHeight;

  final bool isEnhanced;

  final EnhancePreset? selectedPreset;

  final FilterSettings? filterSettings;

  final List<SignatureOverlay> signatures;



  /// Path used for thumbnails and UI display.

  String get effectiveImagePath => enhancedImagePath ?? imagePath;



  /// Bytes for PDF export (enhanced HQ preferred).

  Future<Uint8List?> resolveExportBytes() async {

    if (enhancedExportBytes != null && enhancedExportBytes!.isNotEmpty) {

      return enhancedExportBytes;

    }

    final hq = await readOriginalHighQualityBytes();

    if (hq != null && hq.isNotEmpty) return hq;

    return _readBytesFromPath(effectiveImagePath);

  }



  Future<Uint8List?> readOriginalHighQualityBytes() async {

    if (originalImageBytes != null && originalImageBytes!.isNotEmpty) {

      return originalImageBytes;

    }

    final path = originalImagePath ?? imagePath;

    return _readBytesFromPath(path);

  }



  ScannedPage copyWith({

    String? id,

    String? imagePath,

    String? filter,

    String? originalImagePath,

    String? enhancedImagePath,

    Uint8List? originalImageBytes,

    Uint8List? previewImageBytes,

    Uint8List? enhancedPreviewBytes,

    Uint8List? enhancedExportBytes,

    int? originalWidth,

    int? originalHeight,

    bool? isEnhanced,

    EnhancePreset? selectedPreset,

    FilterSettings? filterSettings,

    List<SignatureOverlay>? signatures,

  }) {

    return ScannedPage(

      id: id ?? this.id,

      imagePath: imagePath ?? this.imagePath,

      filter: filter ?? this.filter,

      originalImagePath: originalImagePath ?? this.originalImagePath,

      enhancedImagePath: enhancedImagePath ?? this.enhancedImagePath,

      originalImageBytes: originalImageBytes ?? this.originalImageBytes,

      previewImageBytes: previewImageBytes ?? this.previewImageBytes,

      enhancedPreviewBytes: enhancedPreviewBytes ?? this.enhancedPreviewBytes,

      enhancedExportBytes: enhancedExportBytes ?? this.enhancedExportBytes,

      originalWidth: originalWidth ?? this.originalWidth,

      originalHeight: originalHeight ?? this.originalHeight,

      isEnhanced: isEnhanced ?? this.isEnhanced,

      selectedPreset: selectedPreset ?? this.selectedPreset,

      filterSettings: filterSettings ?? this.filterSettings,

      signatures: signatures ?? this.signatures,

    );

  }



  bool get hasSignatures => signatures.isNotEmpty;



  bool get hasEnhancement =>

      isEnhanced ||

      (enhancedImagePath != null && enhancedImagePath != originalImagePath);



  static Future<Uint8List?> _readBytesFromPath(String? path) async {

    if (path == null) return null;

    final file = File(path);

    if (!await file.exists()) return null;

    return file.readAsBytes();

  }

}

