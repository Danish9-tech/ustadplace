import 'dart:typed_data';
import 'package:http/http.dart' as http;

Future<Uint8List> readRecordedAudioBytes(String pathOrUrl) async {
  final resp = await http.get(Uri.parse(pathOrUrl));
  return resp.bodyBytes;
}
