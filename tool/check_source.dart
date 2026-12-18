import 'dart:convert';
import 'dart:io';

import 'package:cookmate/seed_data.dart';
import 'package:crypto/crypto.dart';

void main(List<String> args) {
  final source = Directory(args.isEmpty ? '../CookMate-master' : args.single);
  final result = Process.runSync('node', [
    '-e',
    '''
const fs = require('node:fs');
const vm = require('node:vm');
const data = { window: {} };
vm.runInNewContext(fs.readFileSync(process.argv[1], 'utf8'), data, {
  timeout: 1000,
  contextCodeGeneration: { strings: false, wasm: false }
});
process.stdout.write(JSON.stringify(data.window.seedRecipes));
''',
    '${source.path}/js/data.js',
  ]);
  if (result.exitCode != 0) throw StateError(result.stderr.toString());
  final original = jsonDecode(result.stdout as String) as List;
  if (original.length != seedRecipes.length) {
    throw StateError('Recipe count mismatch');
  }
  for (var index = 0; index < original.length; index++) {
    final expected = original[index] as Map;
    final actual = seedRecipes[index].toJson();
    if (expected.length != actual.length) {
      throw StateError('Field count: ${actual['id']}');
    }
    for (final key in expected.keys) {
      if (jsonEncode(expected[key]) != jsonEncode(actual[key])) {
        throw StateError('Field mismatch: ${actual['id']}.$key');
      }
    }
    _checkFile(
      '${source.path}/${expected['image']}',
      'assets/${actual['image']}',
    );
  }
  _checkFile('${source.path}/assets/hero-food.webp', heroPhotoAsset);
  stdout.writeln(
    '${original.length} recipes match field for field. All 13 food photos match byte for byte.',
  );
}

void _checkFile(String source, String local) {
  final a = sha256.convert(File(source).readAsBytesSync());
  final b = sha256.convert(File(local).readAsBytesSync());
  if (a != b) throw StateError('Photo mismatch: $local');
}
