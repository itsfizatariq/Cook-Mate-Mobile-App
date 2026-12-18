import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Resizes a picked image to at most 800 px on the long edge, flattens it on
/// white, and returns a JPEG data URL at quality 76 like the web prototype.
String resizePhotoDataUrl(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw StateError('Unsupported image');
  final scale = math.min(1.0, 800 / math.max(decoded.width, decoded.height));
  final width = math.max(1, (decoded.width * scale).round());
  final height = math.max(1, (decoded.height * scale).round());
  final resized = scale < 1
      ? img.copyResize(
          decoded,
          width: width,
          height: height,
          interpolation: img.Interpolation.linear,
        )
      : decoded;
  final canvas = img.Image(width: width, height: height);
  img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(canvas, resized, dstX: 0, dstY: 0);
  final jpg = img.encodeJpg(canvas, quality: 76);
  return 'data:image/jpeg;base64,${base64Encode(jpg)}';
}
