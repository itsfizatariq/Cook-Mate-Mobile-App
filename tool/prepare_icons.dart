import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as image;

void main() {
  final temporary = Directory.systemTemp.createTempSync('cookmate-icons-');
  try {
    final markPath = '${temporary.path}/mark.png';
    _rasterize('assets/images/cookmate-icon.svg', markPath, maxEdge: 768);
    _rasterize(
      'assets/images/placeholder.svg',
      'assets/images/placeholder.png',
    );
    final mark = image.decodePng(File(markPath).readAsBytesSync())!;

    void write(String path, int size) {
      final artSize = (size * 0.66).round();
      final art = image.copyResize(mark, width: artSize);
      final square = image.Image(width: size, height: size, numChannels: 3);
      image.fill(square, color: image.ColorRgb8(255, 248, 239));
      image.compositeImage(
        square,
        art,
        dstX: (size - art.width) ~/ 2,
        dstY: (size - art.height) ~/ 2,
      );
      File(path).writeAsBytesSync(image.encodePng(square));
    }

    const android = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in android.entries) {
      write(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final catalog =
        jsonDecode(File('$ios/Contents.json').readAsStringSync()) as Map;
    for (final slot in catalog['images'] as List) {
      final size = double.parse((slot['size'] as String).split('x').first);
      final scale = int.parse((slot['scale'] as String).replaceAll('x', ''));
      write('$ios/${slot['filename']}', (size * scale).round());
    }
  } finally {
    temporary.deleteSync(recursive: true);
  }
}

void _rasterize(String source, String output, {int? maxEdge}) {
  final result = Process.runSync('sips', [
    if (maxEdge != null) ...['-Z', '$maxEdge'],
    '-s',
    'format',
    'png',
    source,
    '--out',
    output,
  ]);
  if (result.exitCode != 0) {
    throw StateError('${result.stdout}${result.stderr}');
  }
}
