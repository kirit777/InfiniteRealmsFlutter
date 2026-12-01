import 'dart:io';
import 'dart:typed_data';

Future<String?> writeTempAudioFile(String fileName, Uint8List bytes) async {
  try {
    final Directory dir =
        Directory('${Directory.systemTemp.path}/infinite_realms_audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final File file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  } catch (_) {
    return null;
  }
}