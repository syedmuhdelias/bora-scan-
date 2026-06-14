import 'dart:typed_data';



import 'package:crop_your_image/crop_your_image.dart';

import 'package:flutter/material.dart';



class CropScreen extends StatefulWidget {

  const CropScreen({

    required this.imageBytes,

    super.key,

  });



  final Uint8List imageBytes;



  @override

  State<CropScreen> createState() => _CropScreenState();

}



class _CropScreenState extends State<CropScreen> {

  final CropController _controller = CropController();

  bool _cropping = false;



  @override

  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(title: const Text('Crop Page')),

      body: Stack(

        children: [

          Crop(

            image: widget.imageBytes,

            controller: _controller,

            onCropped: (result) {

              if (!mounted) return;

              try {

                switch (result) {

                  case CropSuccess(:final croppedImage):

                    if (croppedImage.isEmpty) {

                      throw Exception('Cropped image is empty.');

                    }

                    Navigator.of(context).pop<Uint8List>(croppedImage);

                    break;

                  case CropFailure():

                    throw Exception('Cropping failed.');

                }

              } catch (_) {

                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(

                  const SnackBar(content: Text('Cropping failed. Please try again.')),

                );

                setState(() => _cropping = false);

              }

            },

          ),

          if (_cropping)

            const Positioned.fill(

              child: ColoredBox(

                color: Colors.black26,

                child: Center(child: CircularProgressIndicator()),

              ),

            ),

        ],

      ),

      bottomNavigationBar: Padding(

        padding: const EdgeInsets.all(16),

        child: FilledButton(

          onPressed: _cropping

              ? null

              : () {

                  try {

                    if (!mounted) return;

                    setState(() => _cropping = true);

                    _controller.crop();

                  } catch (_) {

                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(

                      const SnackBar(content: Text('Unable to apply crop.')),

                    );

                    setState(() => _cropping = false);

                  }

                },

          child: const Text('Apply Crop'),

        ),

      ),

    );

  }

}

