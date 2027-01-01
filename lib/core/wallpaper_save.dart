import 'dart:typed_data';
import 'wallpaper_save_impl.dart'
    if (dart.library.io) 'wallpaper_save_io.dart' as impl;

/// Save a generated wallpaper PNG. Returns saved path, or null on web
/// (preview only there — labelled in UI).
Future<String?> saveWallpaperPng(Uint8List bytes, String name) =>
    impl.saveWallpaperPng(bytes, name);
