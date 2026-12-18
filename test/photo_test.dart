import 'dart:convert';
import 'dart:typed_data';

import 'package:cookmate/photo_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

void main() {
  test('recipe photos are resized and transparency becomes white', () {
    final original = image.Image(width: 1000, height: 500, numChannels: 4);
    final url = resizePhotoDataUrl(image.encodePng(original));

    expect(url, startsWith('data:image/jpeg;base64,'));
    final jpeg = image.decodeJpg(base64Decode(url.split(',').last))!;
    expect([jpeg.width, jpeg.height], [800, 400]);
    expect(jpeg.getPixel(0, 0).r, greaterThan(250));
  });

  test('invalid image bytes are rejected', () {
    expect(() => resizePhotoDataUrl(Uint8List(0)), throwsStateError);
  });
}
