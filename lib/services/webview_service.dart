import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';

/// Service untuk komunikasi dengan WebView via PostMessage
class WebViewService {
  /// Kirim thumbnail foto (base64) ke WebView untuk preview instant
  /// Thumbnail kecil (~200x200px) supaya cepat load
  /// 
  /// Format message: { "type": "PHOTO_THUMBNAIL", "thumbnail": "base64...", "fileName": "..." }
  static Future<void> sendPhotoThumbnail(
    WebViewController controller,
    String thumbnailBase64,
    String fileName,
  ) async {
    final message = json.encode({
      'type': 'PHOTO_THUMBNAIL',
      'thumbnail': thumbnailBase64,
      'fileName': fileName,
    });
    
    await controller.runJavaScript(
      'window.postMessage($message, "*");',
    );
  }

  /// Kirim URL foto ke WebView setelah upload berhasil
  /// 
  /// Format message: { "type": "PHOTO_UPLOADED", "url": "https://..." }
  static Future<void> sendPhotoUrl(
    WebViewController controller,
    String photoUrl,
  ) async {
    final message = json.encode({
      'type': 'PHOTO_UPLOADED',
      'url': photoUrl,
    });
    
    // Kirim message ke WebView
    await controller.runJavaScript(
      'window.postMessage($message, "*");',
    );
  }

  /// Kirim error message ke WebView jika upload gagal
  /// 
  /// Format message: { "type": "PHOTO_UPLOAD_ERROR", "error": "..." }
  static Future<void> sendError(
    WebViewController controller,
    String error,
  ) async {
    final message = json.encode({
      'type': 'PHOTO_UPLOAD_ERROR',
      'error': error,
    });
    
    await controller.runJavaScript(
      'window.postMessage($message, "*");',
    );
  }

  /// Kirim loading state ke WebView
  /// 
  /// Format message: { "type": "PHOTO_UPLOADING" }
  static Future<void> sendUploading(WebViewController controller) async {
    final message = json.encode({
      'type': 'PHOTO_UPLOADING',
    });
    
    await controller.runJavaScript(
      'window.postMessage($message, "*");',
    );
  }
}
