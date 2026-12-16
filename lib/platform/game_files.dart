import 'dart:io';

import 'package:path_provider/path_provider.dart';

// Let each platform resolve its own application support directory.
Future<File> _supportFile(String name) async {
  final directory = await getApplicationSupportDirectory();
  return File.fromUri(directory.uri.resolve(name));
}

Future<File> progressFile() => _supportFile('maze-v1.json');

Future<File> settingsFile() => _supportFile('settings.json');
