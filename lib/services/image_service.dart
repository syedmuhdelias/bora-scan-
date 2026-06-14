import 'dart:math' as math;
import 'dart:typed_data';

import 'package:borascan/models/filter_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Legacy enum kept for any remaining references.
enum DocumentFilter { original, scanner, clear, blackWhite, grayscale, sketch }

class ImageQualityInfo {
  const ImageQualityInfo({
    required this.width,
    required this.height,
    required this.fileSizeBytes,
    required this.aspectRatio,
  });

  final int width;
  final int height;
  final int fileSizeBytes;
  final double aspectRatio;
}

class ImageService {
  Future<ImageQualityInfo> inspectImageQuality(Uint8List bytes) {
    return compute(_inspectImageQualityWorker, bytes);
  }

  Future<Uint8List> preparePreviewImage(Uint8List inputBytes) {
    return prepareForEditing(inputBytes, maxWidth: 1600, quality: 80);
  }

  Future<Uint8List> prepareExportImage(Uint8List inputBytes) {
    return prepareForEditing(inputBytes, maxWidth: 2400, quality: 85);
  }

  Future<Uint8List> prepareForPreview(Uint8List inputBytes) =>
      preparePreviewImage(inputBytes);

  Future<Uint8List> prepareForExport(Uint8List inputBytes) =>
      prepareExportImage(inputBytes);

  Future<Uint8List> applyEnhancementForPreview({
    required Uint8List previewBytes,
    required EnhancePreset preset,
    required FilterSettings settings,
  }) =>
      applyEnhancement(
        inputBytes: previewBytes,
        preset: preset,
        settings: settings,
        maxLongEdge: 1600,
      );

  Future<Uint8List> applyEnhancementForExport({
    required Uint8List originalHighQualityBytes,
    required EnhancePreset preset,
    required FilterSettings settings,
  }) =>
      applyEnhancement(
        inputBytes: originalHighQualityBytes,
        preset: preset,
        settings: settings,
        maxLongEdge: 2000,
        jpegQuality: 95,
      );

  Future<Uint8List> prepareForEditing(
    Uint8List inputBytes, {
    int maxWidth = 1600,
    int quality = 90,
  }) {
    return compute(
      _prepareForEditingWorker,
      _PrepareArgs(bytes: inputBytes, maxWidth: maxWidth, quality: quality),
    );
  }

  Future<Uint8List> prepareForPdf(Uint8List inputBytes) {
    return compute(_prepareForPdfWorker, inputBytes);
  }

  Future<Uint8List> applyEnhancement({
    required Uint8List inputBytes,
    required EnhancePreset preset,
    required FilterSettings settings,
    int maxLongEdge = 2400,
    int jpegQuality = 92,
  }) {
    if (preset == EnhancePreset.original &&
        settings == FilterSettings.forPreset(EnhancePreset.original)) {
      return Future.value(inputBytes);
    }

    return compute(
      _applyEnhancementWorker,
      _EnhancementArgs(
        bytes: inputBytes,
        presetIndex: preset.index,
        settings: settings,
        maxLongEdge: maxLongEdge,
        jpegQuality: jpegQuality,
      ),
    );
  }

  Future<Uint8List> applyDocumentFilter({
    required Uint8List inputBytes,
    required DocumentFilter filter,
  }) {
    final preset = _legacyFilterToPreset(filter);

    return applyEnhancement(
      inputBytes: inputBytes,
      preset: preset,
      settings: FilterSettings.forPreset(preset),
    );
  }

  Future<Uint8List> applyToneAdjustments({
    required Uint8List inputBytes,
    required double brightness,
    required double contrast,
  }) {
    final settings = FilterSettings.defaults.copyWith(
      brightness: ((brightness - 1.0) * 100).clamp(-100, 100).toDouble(),
      contrast: ((contrast - 1.0) * 100).clamp(-100, 100).toDouble(),
    );

    return applyEnhancement(
      inputBytes: inputBytes,
      preset: EnhancePreset.original,
      settings: settings,
    );
  }

  EnhancePreset _legacyFilterToPreset(DocumentFilter filter) {
    switch (filter) {
      case DocumentFilter.original:
        return EnhancePreset.original;
      case DocumentFilter.scanner:
        return EnhancePreset.scanner;
      case DocumentFilter.clear:
        return EnhancePreset.clear;
      case DocumentFilter.blackWhite:
        return EnhancePreset.blackWhite;
      case DocumentFilter.grayscale:
        return EnhancePreset.grayscale;
      case DocumentFilter.sketch:
        return EnhancePreset.sketch;
    }
  }
}

class _PrepareArgs {
  const _PrepareArgs({
    required this.bytes,
    required this.maxWidth,
    required this.quality,
  });

  final Uint8List bytes;
  final int maxWidth;
  final int quality;
}

class _EnhancementArgs {
  const _EnhancementArgs({
    required this.bytes,
    required this.presetIndex,
    required this.settings,
    required this.maxLongEdge,
    required this.jpegQuality,
  });

  final Uint8List bytes;
  final int presetIndex;
  final FilterSettings settings;
  final int maxLongEdge;
  final int jpegQuality;
}

ImageQualityInfo _inspectImageQualityWorker(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);

  if (decoded == null) {
    throw Exception('Unable to decode image for quality inspection.');
  }

  final oriented = img.bakeOrientation(decoded);

  return ImageQualityInfo(
    width: oriented.width,
    height: oriented.height,
    fileSizeBytes: bytes.lengthInBytes,
    aspectRatio: oriented.width / oriented.height,
  );
}

Uint8List _prepareForEditingWorker(_PrepareArgs args) {
  final decoded = img.decodeImage(args.bytes);

  if (decoded == null) {
    throw Exception('Unable to decode image bytes for prepareForEditing.');
  }

  final oriented = img.bakeOrientation(decoded);
  final shouldResize = oriented.width > args.maxWidth;

  final resized = shouldResize
      ? img.copyResize(
          oriented,
          width: args.maxWidth,
          interpolation: img.Interpolation.average,
        )
      : oriented;

  return Uint8List.fromList(
    img.encodeJpg(resized, quality: args.quality),
  );
}

Uint8List _prepareForPdfWorker(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);

  if (decoded == null) {
    throw Exception('Unable to decode image bytes for PDF export.');
  }

  final oriented = img.bakeOrientation(decoded);
  final resized = _resizeKeepingDetails(oriented, maxLongEdge: 2480);

  return Uint8List.fromList(
    img.encodeJpg(resized, quality: 95),
  );
}

Uint8List _applyEnhancementWorker(_EnhancementArgs args) {
  final preset = EnhancePreset.values[args.presetIndex];

  final decoded = img.decodeImage(args.bytes);

  if (decoded == null) {
    throw Exception('Unable to decode image bytes for enhancement.');
  }

  var image = img.bakeOrientation(decoded);

  // Do not force rotate based only on width/height.
  // img.bakeOrientation already handles EXIF orientation.
  image = _autoRotateImage(image);

  image = _resizeKeepingDetails(
    image,
    maxLongEdge: args.maxLongEdge,
  );

  switch (preset) {
    case EnhancePreset.original:
      image = img.Image.from(image);
      break;

    case EnhancePreset.auto:
      image = _applyAutoFilter(image);
      break;

    case EnhancePreset.scanner:
      image = _applyScannerFilter(image);
      break;

    case EnhancePreset.clear:
      image = _applyClearFilter(image);
      break;

    case EnhancePreset.blackWhite:
      image = _applyBlackWhiteFilter(image, args.settings.threshold);
      break;

    case EnhancePreset.grayscale:
      image = _applyGrayscaleFilter(image);
      break;

    case EnhancePreset.sketch:
      image = _applySketchFilter(image, args.settings.details);
      break;

    case EnhancePreset.receipt:
      image = _applyReceiptFilter(image);
      break;

    case EnhancePreset.softClean:
      image = _applySoftCleanFilter(image);
      break;
  }

  image = _applyCustomAdjustments(image, args.settings, preset);

  // Add clean white A4 background.
  image = _addA4Background(image);

  final usePng = preset == EnhancePreset.blackWhite;

  return Uint8List.fromList(
    usePng
        ? img.encodePng(image)
        : img.encodeJpg(image, quality: args.jpegQuality),
  );
}

img.Image _applySoftCleanFilter(img.Image source) {
  var working = img.gaussianBlur(img.Image.from(source), radius: 1);

  working = img.adjustColor(
    working,
    contrast: 1.08,
    brightness: 1.05,
    saturation: 0.95,
  );

  return _softUnsharpMask(working, amount: 0.65);
}

img.Image _applyAutoFilter(img.Image source) {
  var working = _applyScannerFilter(source);

  working = img.adjustColor(
    working,
    contrast: 1.08,
    brightness: 1.04,
  );

  return _softUnsharpMask(working, amount: 0.75);
}

img.Image _applyScannerFilter(img.Image source) {
  img.Image working = img.gaussianBlur(img.Image.from(source), radius: 1);

  final histogram = List<int>.filled(256, 0);
  final luminance = Uint8List(working.width * working.height);

  var pointer = 0;

  for (var y = 0; y < working.height; y++) {
    for (var x = 0; x < working.width; x++) {
      final pixel = working.getPixel(x, y);

      final lum = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b)
          .round()
          .clamp(0, 255)
          .toInt();

      luminance[pointer++] = lum;
      histogram[lum]++;
    }
  }

  final total = working.width * working.height;
  final lowTarget = (total * 0.02).round();
  final highTarget = (total * 0.98).round();

  var low = 0;
  var high = 255;
  var cumulative = 0;

  for (var i = 0; i < 256; i++) {
    cumulative += histogram[i];

    if (cumulative >= lowTarget) {
      low = i;
      break;
    }
  }

  cumulative = 0;

  for (var i = 0; i < 256; i++) {
    cumulative += histogram[i];

    if (cumulative >= highTarget) {
      high = i;
      break;
    }
  }

  if (high <= low) {
    low = 12;
    high = 245;
  }

  const gamma = 0.84;

  pointer = 0;

  for (var y = 0; y < working.height; y++) {
    for (var x = 0; x < working.width; x++) {
      var value = ((luminance[pointer++] - low) * 255 / (high - low))
          .clamp(0, 255)
          .toDouble();

      value = 255 *
          math
              .pow(
                (value / 255).clamp(0.0, 1.0),
                gamma,
              )
              .toDouble();

      if (value > 205) {
        value = (value + (255 - value) * 0.60).clamp(0, 255).toDouble();
      } else if (value < 95) {
        value = (value * 0.68).clamp(0, 255).toDouble();
      }

      final out = value.round().clamp(0, 255).toInt();

      working.setPixelRgb(x, y, out, out, out);
    }
  }

  working = img.adjustColor(
    working,
    contrast: 1.32,
    brightness: 1.14,
  );

  return _softUnsharpMask(working, amount: 1.05);
}

img.Image _applyClearFilter(img.Image source) {
  var working = img.gaussianBlur(img.Image.from(source), radius: 1);

  working = img.adjustColor(
    working,
    contrast: 1.16,
    brightness: 1.10,
    saturation: 0.92,
  );

  return _softUnsharpMask(working, amount: 0.85);
}

img.Image _applyBlackWhiteFilter(img.Image source, double threshold) {
  final gray = img.grayscale(img.Image.from(source));

  _autoContrast(gray);

  final thresh = threshold.round().clamp(0, 255);

  for (var y = 0; y < gray.height; y++) {
    for (var x = 0; x < gray.width; x++) {
      final value = gray.getPixel(x, y).r > (thresh - 8) ? 255 : 0;
      gray.setPixelRgb(x, y, value, value, value);
    }
  }

  return gray;
}

img.Image _applyGrayscaleFilter(img.Image source) {
  var working = img.grayscale(img.Image.from(source));

  _autoContrast(working);

  working = img.adjustColor(
    working,
    brightness: 1.06,
    contrast: 1.18,
  );

  return _softUnsharpMask(working, amount: 0.9);
}

img.Image _applySketchFilter(img.Image source, double sketchDetail) {
  final gray = img.grayscale(img.Image.from(source));
  final denoised = img.gaussianBlur(gray, radius: 1);
  final detail = sketchDetail / 100;

  final highContrast = img.adjustColor(
    denoised,
    brightness: 1.08 + detail * 0.04,
    contrast: 1.18 + detail * 0.08,
  );

  final threshold = (_otsuThreshold(highContrast) * (0.9 + detail * 0.2))
      .round()
      .clamp(110, 188);

  final output = img.Image.from(highContrast);

  for (var y = 0; y < output.height; y++) {
    for (var x = 0; x < output.width; x++) {
      final px = output.getPixel(x, y);
      final v = px.r.toDouble();

      final preserve = 1 - detail * 0.35;

      final localBoost = v < threshold
          ? v * (0.77 + preserve * 0.08)
          : v + (255 - v) * (0.28 + detail * 0.06);

      final finalV = localBoost.clamp(0, 255).round().toInt();

      output.setPixelRgb(x, y, finalV, finalV, finalV);
    }
  }

  return _softUnsharpMask(
    output,
    amount: 0.85 + detail * 0.2,
  );
}

img.Image _autoRotateImage(img.Image source) {
  return img.Image.from(source);
}

img.Image _applyReceiptFilter(img.Image source) {
  var working = _applyScannerFilter(source);

  working = img.adjustColor(
    working,
    contrast: 1.22,
    brightness: 1.08,
  );

  return _softUnsharpMask(working, amount: 1.1);
}

img.Image _applyCustomAdjustments(
  img.Image image,
  FilterSettings settings,
  EnhancePreset preset,
) {
  var working = img.Image.from(image);

  if (settings.brightness.abs() > 0.5 || settings.contrast.abs() > 0.5) {
    working = img.adjustColor(
      working,
      brightness: 1 + settings.brightness / 200,
      contrast: 1 + settings.contrast / 100,
    );
  }

  if (settings.saturation.abs() > 0.5) {
    working = img.adjustColor(
      working,
      saturation: (1 + settings.saturation / 100).clamp(0, 2).toDouble(),
    );
  }

  if (settings.details > 0.5) {
    working = _softUnsharpMask(
      working,
      amount: 0.35 + settings.details / 130,
    );

    working = img.adjustColor(
      working,
      contrast: 1 + settings.details / 400,
    );
  }

  if (settings.whiten > 0.5) {
    working = _applyWhitePoint(working, settings.whiten);
  }

  if (settings.textDark > 0.5) {
    working = _applyBlackPoint(working, settings.textDark);
  }

  if (settings.shadow > 0.5) {
    working = _applyShadowRemoval(working, settings.shadow);
  }

  if (settings.noise > 0.5) {
    final radius = (settings.noise / 50).round().clamp(0, 2);

    if (radius > 0) {
      working = img.gaussianBlur(working, radius: radius);
    }
  }

  if (settings.sharpness > 0.5) {
    working = _softUnsharpMask(
      working,
      amount: 0.4 + settings.sharpness / 120,
    );
  }

  if (preset == EnhancePreset.blackWhite && settings.threshold != 128) {
    working = _applyBlackWhiteFilter(working, settings.threshold);
  }

  return working;
}

img.Image _applyWhitePoint(img.Image image, double amount) {
  final strength = amount / 100;
  final out = img.Image.from(image);

  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final p = out.getPixel(x, y);
      final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;

      if (lum > 170) {
        final boost = ((255 - lum) * strength * 0.85).round();

        final r = (p.r + boost).clamp(0, 255).toInt();
        final g = (p.g + boost).clamp(0, 255).toInt();
        final b = (p.b + boost).clamp(0, 255).toInt();

        out.setPixelRgb(x, y, r, g, b);
      }
    }
  }

  return out;
}

img.Image _applyBlackPoint(img.Image image, double amount) {
  final strength = amount / 100;
  final out = img.Image.from(image);

  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final p = out.getPixel(x, y);
      final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;

      if (lum < 175) {
        final factor =
            1 - strength * (1 - lum / 175).clamp(0.0, 1.0).toDouble() * 0.55;

        final r = (p.r * factor).round().clamp(0, 255).toInt();
        final g = (p.g * factor).round().clamp(0, 255).toInt();
        final b = (p.b * factor).round().clamp(0, 255).toInt();

        out.setPixelRgb(x, y, r, g, b);
      }
    }
  }

  return out;
}

img.Image _applyShadowRemoval(img.Image image, double amount) {
  final strength = amount / 100;
  final out = img.Image.from(image);

  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final p = out.getPixel(x, y);
      final lum = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;

      if (lum > 60 && lum < 200) {
        final lift = ((200 - lum) * strength * 0.12).round();

        final r = (p.r + lift).clamp(0, 255).toInt();
        final g = (p.g + lift).clamp(0, 255).toInt();
        final b = (p.b + lift).clamp(0, 255).toInt();

        out.setPixelRgb(x, y, r, g, b);
      }
    }
  }

  return out;
}

img.Image _resizeKeepingDetails(
  img.Image image, {
  required int maxLongEdge,
}) {
  final longEdge = math.max(image.width, image.height);

  if (longEdge <= maxLongEdge) {
    return img.Image.from(image);
  }

  final ratio = maxLongEdge / longEdge;
  final width = (image.width * ratio).round();
  final height = (image.height * ratio).round();

  return img.copyResize(
    image,
    width: width,
    height: height,
    interpolation: img.Interpolation.cubic,
  );
}

img.Image _softUnsharpMask(
  img.Image source, {
  double amount = 1.0,
}) {
  final blurred = img.gaussianBlur(
    img.Image.from(source),
    radius: 1,
  );

  final out = img.Image.from(source);

  for (var y = 0; y < out.height; y++) {
    for (var x = 0; x < out.width; x++) {
      final s = source.getPixel(x, y);
      final b = blurred.getPixel(x, y);

      final r = _clampTo8Bit(s.r + (s.r - b.r) * amount);
      final g = _clampTo8Bit(s.g + (s.g - b.g) * amount);
      final bl = _clampTo8Bit(s.b + (s.b - b.b) * amount);

      out.setPixelRgb(x, y, r, g, bl);
    }
  }

  return out;
}

int _clampTo8Bit(num value) {
  return value.round().clamp(0, 255).toInt();
}

void _autoContrast(img.Image image) {
  var minV = 255;
  var maxV = 0;

  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final value = image.getPixel(x, y).r;

      if (value < minV) {
        minV = value.toInt();
      }

      if (value > maxV) {
        maxV = value.toInt();
      }
    }
  }

  if (maxV <= minV) {
    return;
  }

  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final value = image.getPixel(x, y).r;

      final out = ((value - minV) * 255 / (maxV - minV))
          .round()
          .clamp(0, 255)
          .toInt();

      image.setPixelRgb(x, y, out, out, out);
    }
  }
}

int _otsuThreshold(img.Image image) {
  final hist = List<int>.filled(256, 0);
  final total = image.width * image.height;

  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      hist[image.getPixel(x, y).r.toInt()]++;
    }
  }

  var sum = 0.0;

  for (var i = 0; i < 256; i++) {
    sum += i * hist[i];
  }

  var sumB = 0.0;
  var wB = 0;
  var maxVariance = 0.0;
  var threshold = 150;

  for (var i = 0; i < 256; i++) {
    wB += hist[i];

    if (wB == 0) {
      continue;
    }

    final wF = total - wB;

    if (wF == 0) {
      break;
    }

    sumB += i * hist[i];

    final mB = sumB / wB;
    final mF = (sum - sumB) / wF;

    final between = wB * wF * (mB - mF) * (mB - mF);

    if (between > maxVariance) {
      maxVariance = between;
      threshold = i;
    }
  }

  if (threshold <= 0 || threshold >= 255) {
    return 150;
  }

  return threshold;
}

/// Add white A4 background behind the document.
///
/// This keeps portrait images as portrait A4 and landscape images as landscape A4.
/// It does not rotate the scan.
img.Image _addA4Background(img.Image source) {
  const portraitA4Ratio = 210 / 297;
  const landscapeA4Ratio = 297 / 210;

  final sourceRatio = source.width / source.height;

  final targetRatio =
      source.width >= source.height ? landscapeA4Ratio : portraitA4Ratio;

  late img.Image canvas;
  late int offsetX;
  late int offsetY;

  if (sourceRatio > targetRatio) {
    final canvasWidth = source.width;
    final canvasHeight = (canvasWidth / targetRatio).round();

    canvas = img.Image(
      width: canvasWidth,
      height: canvasHeight,
    );

    img.fill(
      canvas,
      color: img.ColorRgba8(255, 255, 255, 255),
    );

    offsetX = 0;
    offsetY = (canvasHeight - source.height) ~/ 2;
  } else {
    final canvasHeight = source.height;
    final canvasWidth = (canvasHeight * targetRatio).round();

    canvas = img.Image(
      width: canvasWidth,
      height: canvasHeight,
    );

    img.fill(
      canvas,
      color: img.ColorRgba8(255, 255, 255, 255),
    );

    offsetX = (canvasWidth - source.width) ~/ 2;
    offsetY = 0;
  }

  img.compositeImage(
    canvas,
    source,
    dstX: offsetX,
    dstY: offsetY,
  );

  return canvas;
}
