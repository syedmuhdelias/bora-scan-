import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  XFile? _captured;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      if (mounted) Navigator.of(context).pop<String?>(null);
      return;
    }
    _controller = CameraController(cameras.first, ResolutionPreset.medium);
    await _controller!.initialize();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    final file = await _controller!.takePicture();
    setState(() => _captured = file);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capture Document')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _captured == null
                      ? CameraPreview(_controller!)
                      : Image.file(File(_captured!.path), fit: BoxFit.contain),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      OutlinedButton(
                        onPressed: _captured == null
                            ? null
                            : () => setState(() => _captured = null),
                        child: const Text('Retake'),
                      ),
                      FilledButton(
                        onPressed: _captured == null ? _capture : null,
                        child: const Text('Capture'),
                      ),
                      FilledButton.tonal(
                        onPressed: _captured == null
                            ? null
                            : () => Navigator.of(context).pop(_captured!.path),
                        child: const Text('Confirm'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
