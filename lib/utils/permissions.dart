import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

/// Helper untuk handle permissions
class PermissionHelper {
  /// Request camera permission
  static Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  /// Request photos/storage permission
  /// Untuk Android 13+ (API 33+), image_picker handle permission sendiri
  /// Jadi kita skip manual permission check
  static Future<bool> requestPhotosPermission() async {
    // Untuk Android 13+, image_picker sudah handle permission sendiri
    // Kita return true agar tidak block user
    if (Platform.isAndroid) {
      // Check Android version
      // Untuk Android 13+ (API 33+), gunakan Permission.photos
      // Untuk Android 12 ke bawah, gunakan Permission.storage
      
      // Coba request photos dulu (untuk Android 13+)
      var status = await Permission.photos.request();
      
      if (status.isGranted) {
        return true;
      }
      
      // Jika photos tidak granted, coba storage (untuk Android 12 ke bawah)
      status = await Permission.storage.request();
      
      if (status.isGranted) {
        return true;
      }
      
      // Jika masih tidak granted, return true anyway
      // Karena image_picker akan handle permission sendiri
      return true;
    }
    
    // Untuk iOS
    final status = await Permission.photos.request();
    return status.isGranted;
  }

  /// Cek apakah camera permission sudah granted
  static Future<bool> isCameraGranted() async {
    return await Permission.camera.isGranted;
  }

  /// Cek apakah photos permission sudah granted
  static Future<bool> isPhotosGranted() async {
    if (Platform.isAndroid) {
      // Check both photos and storage
      final photosGranted = await Permission.photos.isGranted;
      final storageGranted = await Permission.storage.isGranted;
      return photosGranted || storageGranted;
    }
    return await Permission.photos.isGranted;
  }

  /// Buka settings jika permission permanently denied
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}
