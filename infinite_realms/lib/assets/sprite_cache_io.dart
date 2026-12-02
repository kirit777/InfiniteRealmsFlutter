import 'dart:io';
import 'dart:typed_data';

Directory _cacheDir() =>
    Directory('${Directory.systemTemp.path}/infinite_realms_sprites_v4');

Future<Uint8List?> readCachedSpriteBytes(String fileName) async {
  try {
    final File file = File('${_cacheDir().path}/$fileName');
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  } catch (_) {}
  return null;
}

Future<void> writeCachedSpriteBytes(String fileName, Uint8List bytes) async {
  try {
    final Directory dir = _cacheDir();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final File file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
  } catch (_) {}
}

Future<void> clearCachedSprites() async {
  try {
    final Directory dir = _cacheDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  } catch (_) {}
}