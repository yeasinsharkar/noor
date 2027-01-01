import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String?> saveWallpaperPng(Uint8List bytes, String name) async {
  final dir = await getApplicationDocumentsDirectory();
  final folder = Directory('${dir.path}/noor_wallpapers');
  await folder.create(recursive: true);
  final file = File('${folder.path}/$name.png');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
