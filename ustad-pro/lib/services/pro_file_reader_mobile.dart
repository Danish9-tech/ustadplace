import 'dart:io';
import 'dart:typed_data';

Future<Uint8List> readRecordedAudioBytes(String pathOrUrl) {
  return File(pathOrUrl).readAsBytes();
}
