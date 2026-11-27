import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  // غيري الكلمتين دول بس
  static const _cloudName = 'tka1jhyq';
  static const _uploadPreset = 'lost_found_unsigned';

  final _picker = ImagePicker();

  // يفتح المعرض ويخليكي تختاري صورة
  Future<File?> pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1080,
    );
    return picked == null ? null : File(picked.path);
  }

  // يرفع الصورة ويرجّع اللينك بتاعها
  Future<String?> uploadImage(File file, {String? folder}) async {
    final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload');
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    if (folder != null) request.fields['folder'] = folder;

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      return jsonDecode(body)['secure_url'] as String;
    }
    print('Upload failed: ${response.statusCode} $body');
    return null;
  }
}