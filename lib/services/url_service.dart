import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk mengelola base WebView URL
class UrlService {
  static final UrlService _instance = UrlService._internal();
  factory UrlService() => _instance;
  UrlService._internal();

  static const String _urlKey = 'base_webview_url';

  /// Simpan base URL
  Future<void> saveUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, url);
  }

  /// Ambil base URL
  Future<String?> getUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_urlKey);
  }

  /// Hapus base URL
  Future<void> clearUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_urlKey);
  }

  /// Cek apakah URL sudah tersimpan
  Future<bool> hasUrl() async {
    final url = await getUrl();
    return url != null && url.isNotEmpty;
  }
}
