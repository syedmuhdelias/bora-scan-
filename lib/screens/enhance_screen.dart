import 'dart:io';

import 'dart:typed_data';



import 'package:borascan/models/scanned_page.dart';

import 'package:borascan/screens/enhance_editor_screen.dart';

import 'package:borascan/services/image_service.dart';

import 'package:flutter/material.dart';

import 'package:path_provider/path_provider.dart';

import 'package:uuid/uuid.dart';



/// Scan-flow enhance step: opens full editor and returns a scanned page.

class EnhanceScreen extends StatefulWidget {

  const EnhanceScreen({required this.imageBytes, super.key});



  final Uint8List imageBytes;



  @override

  State<EnhanceScreen> createState() => _EnhanceScreenState();

}



class _EnhanceScreenState extends State<EnhanceScreen> {

  final ImageService _imageService = ImageService();



  @override

  void initState() {

    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) => _openEditor());

  }



  Future<void> _openEditor() async {

    final hqBytes = widget.imageBytes;

    final preview = await _imageService.preparePreviewImage(hqBytes);

    if (!mounted) return;



    final result = await Navigator.push<EnhanceEditorResult>(

      context,

      MaterialPageRoute(

        builder: (_) => EnhanceEditorScreen(

          previewImageBytes: preview,

          originalHighQualityBytes: hqBytes,

          title: 'Enhance & Sign',

        ),

      ),

    );

    if (!mounted) return;

    if (result == null) {

      Navigator.pop(context);

      return;

    }



    final quality = await _imageService.inspectImageQuality(hqBytes);

    final exportBytes = result.enhancedExportBytes;

    if (exportBytes == null || exportBytes.isEmpty) {

      Navigator.pop(context);

      return;

    }



    final originalFile = await _writeTemp(hqBytes, suffix: '_orig');

    final previewFile = await _writeTemp(

      result.enhancedPreviewBytes ?? preview,

      suffix: '_preview',

    );

    if (!mounted) return;



    Navigator.pop<ScannedPage>(

      context,

      ScannedPage(

        imagePath: previewFile.path,

        originalImagePath: originalFile.path,

        enhancedImagePath: previewFile.path,

        originalImageBytes: hqBytes,

        previewImageBytes: preview,

        enhancedPreviewBytes: result.enhancedPreviewBytes,

        enhancedExportBytes: exportBytes,

        originalWidth: quality.width,

        originalHeight: quality.height,

        isEnhanced: true,

        selectedPreset: result.preset,

        filterSettings: result.settings,

        filter: result.preset.name,

      ),

    );

  }



  Future<File> _writeTemp(Uint8List bytes, {required String suffix}) async {

    final dir = await getTemporaryDirectory();

    final file = File('${dir.path}/${const Uuid().v4()}$suffix.jpg');

    await file.writeAsBytes(bytes);

    return file;

  }



  @override

  Widget build(BuildContext context) {

    return const Scaffold(

      body: Center(child: CircularProgressIndicator()),

    );

  }

}

