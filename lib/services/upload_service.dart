import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

/// Service untuk upload foto ke API
class UploadService {
  // TODO: Ganti dengan URL API yang sebenarnya
  static const String uploadUrl = 'https://api.example.com/upload';

  /// Upload foto ke server
  /// 
  /// [photoFile] - File foto yang akan diupload
  /// [accessToken] - Token untuk autentikasi
  /// 
  /// Returns URL foto yang sudah diupload
  /// Throws Exception jika upload gagal
  Future<String> uploadPhoto(File photoFile, String accessToken) async {
    try {
      // Buat multipart request
      var request = http.MultipartRequest('POST', Uri.parse(uploadUrl));
      
      // Tambahkan header authorization
      request.headers['Authorization'] = 'Bearer $accessToken';
      
      // Tambahkan file ke request
      var multipartFile = await http.MultipartFile.fromPath(
        'photo', // field name, sesuaikan dengan API
        photoFile.path,
      );
      request.files.add(multipartFile);
      
      // Kirim request
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      
      // Handle response
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = json.decode(response.body);
        
        // TODO: Sesuaikan dengan format response API
        // Asumsi response: { "url": "https://..." }
        if (responseData['url'] != null) {
          return responseData['url'] as String;
        } else {
          throw Exception('Response tidak mengandung URL foto');
        }
      } else if (response.statusCode == 401) {
        throw Exception('Token tidak valid atau expired');
      } else {
        throw Exception('Upload gagal: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Error saat upload foto: $e');
    }
  }
}
