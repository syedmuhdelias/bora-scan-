import 'dart:typed_data';

class SignatureOverlay {
  const SignatureOverlay({
    required this.id,
    required this.signatureBytes,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.rotation,
    required this.pageIndex,
    this.applyToAllPages = false,
  });

  final String id;
  final Uint8List signatureBytes;
  /// Normalized left position (0–1) relative to page image width.
  final double x;
  /// Normalized top position (0–1) relative to page image height.
  final double y;
  /// Normalized width (0–1) relative to page image width.
  final double width;
  /// Normalized height (0–1) relative to page image height.
  final double height;
  /// Rotation in radians.
  final double rotation;
  final int pageIndex;
  final bool applyToAllPages;

  SignatureOverlay copyWith({
    String? id,
    Uint8List? signatureBytes,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    int? pageIndex,
    bool? applyToAllPages,
  }) {
    return SignatureOverlay(
      id: id ?? this.id,
      signatureBytes: signatureBytes ?? this.signatureBytes,
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      pageIndex: pageIndex ?? this.pageIndex,
      applyToAllPages: applyToAllPages ?? this.applyToAllPages,
    );
  }
}
