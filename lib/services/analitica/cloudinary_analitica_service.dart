import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class CloudinaryAnaliticaService {
  static const _cloudName = 'dgwbo6gvt';
  static const _uploadPreset = 'reportes_preset';

  Future<String?> subirAudio(File archivo) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/auto/upload',
    );
    final request = http.MultipartRequest('POST', uri);
    request.fields['upload_preset'] = _uploadPreset;
    request.files.add(await http.MultipartFile.fromPath('file', archivo.path));
    try {
      final response = await request.send();
      if (response.statusCode == 200) {
        final data = json.decode(await response.stream.bytesToString());
        return data['secure_url'] as String;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
