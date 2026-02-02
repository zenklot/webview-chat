import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import '../services/token_service.dart';
import '../services/upload_service.dart';
import '../services/webview_service.dart';
import '../widgets/photo_picker_bottom_sheet.dart';
import '../utils/permissions.dart';

/// Screen dengan WebView untuk chat
class ChatScreen extends StatefulWidget {
  final String chatUrl;
  final String chatTitle;

  const ChatScreen({
    super.key,
    required this.chatUrl,
    this.chatTitle = 'Chat',
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final WebViewController _controller;
  final TokenService _tokenService = TokenService();
  final UploadService _uploadService = UploadService();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isLoading = true;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  /// Initialize WebView
  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) {
              setState(() {
                _isLoading = true;
              });
            }
          },
          onPageFinished: (url) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onWebResourceError: (error) {
            _showMessage('Error loading page: ${error.description}', isError: true);
          },
        ),
      )
      ..addJavaScriptChannel(
        'FlutterChannel',
        onMessageReceived: (JavaScriptMessage message) {
          _handleWebViewMessage(message.message);
        },
      )
      // Disable zoom
      ..enableZoom(false)
      ..loadRequest(Uri.parse(widget.chatUrl));

    setState(() {
      _isInitialized = true;
    });
  }

  /// Handle message dari WebView
  void _handleWebViewMessage(String message) {
    print('📩 Received message from WebView: $message');
    
    // Parse message dari WebView
    // Expected format: { "type": "REQUEST_PHOTO_UPLOAD" }
    if (message.contains('REQUEST_PHOTO_UPLOAD')) {
      print('🖼️ Photo upload requested!');
      _showPhotoPickerBottomSheet();
    }
  }

  /// Tampilkan bottom sheet untuk pilih foto
  void _showPhotoPickerBottomSheet() {
    PhotoPickerBottomSheet.show(
      context,
      onCameraSelected: () => _pickPhoto(ImageSource.camera),
      onGallerySelected: () => _pickPhoto(ImageSource.gallery),
    );
  }

  /// Pilih foto dari camera atau gallery
  Future<void> _pickPhoto(ImageSource source) async {
    try {
      // Request permission hanya untuk camera
      // Gallery tidak perlu karena image_picker handle sendiri
      if (source == ImageSource.camera) {
        final hasPermission = await PermissionHelper.requestCameraPermission();
        if (!hasPermission) {
          _showPermissionDeniedDialog('Kamera');
          return;
        }
      }

      // Pick image
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80, // Compress image
      );

      if (image != null) {
        await _uploadPhoto(File(image.path));
      }
    } catch (e) {
      print('❌ Error picking photo: $e');
      _showMessage('Error memilih foto: $e', isError: true);
    }
  }

  /// Upload foto ke server
  Future<void> _uploadPhoto(File photoFile) async {
    try {
      print('📤 Starting photo upload...');
      
      // 1. Generate thumbnail (200x200) untuk preview instant
      print('�️ Generating thumbnail...');
      final thumbnailBase64 = await _generateThumbnail(photoFile);
      final fileName = photoFile.path.split('/').last;
      
      // 2. Kirim thumbnail ke WebView DULU (instant preview)
      await WebViewService.sendPhotoThumbnail(_controller, thumbnailBase64, fileName);
      print('✉️ Sent PHOTO_THUMBNAIL to WebView (small base64)');
      
      // 3. Show uploading state
      await WebViewService.sendUploading(_controller);
      print('✉️ Sent PHOTO_UPLOADING to WebView');
      
      // Show loading indicator
      if (mounted) {
        _showMessage('Mengupload foto...');
      }

      // 4. Get token
      final token = await _tokenService.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Access token tidak ditemukan. Silakan set token di halaman Home.');
      }

      // 5. Upload FULL image ke server (background)
      print('⬆️ Uploading full image to server...');
      final photoUrl = await _uploadService.uploadPhoto(photoFile, token);
      print('✅ Upload success! URL: $photoUrl');

      // 6. Kirim URL ke WebView setelah upload berhasil
      // WebView bisa replace thumbnail dengan full image URL
      await WebViewService.sendPhotoUrl(_controller, photoUrl);
      print('✉️ Sent PHOTO_UPLOADED to WebView with URL: $photoUrl');

      if (mounted) {
        _showMessage('Foto berhasil diupload');
      }
    } catch (e) {
      print('❌ Upload failed: $e');
      
      // Kirim error tapi thumbnail sudah terkirim sebelumnya
      // Jadi user tetap bisa lihat preview meskipun upload gagal
      await WebViewService.sendError(_controller, e.toString());
      print('✉️ Sent PHOTO_UPLOAD_ERROR to WebView');
      
      if (mounted) {
        _showMessage('Upload gagal: $e', isError: true);
      }
    }
  }

  /// Generate thumbnail dari foto (200x200px)
  Future<String> _generateThumbnail(File imageFile) async {
    try {
      // Read image file
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(bytes);
      
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Resize to thumbnail (max 200x200, maintain aspect ratio)
      final thumbnail = img.copyResize(
        image,
        width: 200,
        height: 200,
        interpolation: img.Interpolation.average,
      );

      // Encode to JPEG with compression
      final thumbnailBytes = img.encodeJpg(thumbnail, quality: 70);
      
      // Convert to base64
      final base64Thumbnail = base64Encode(thumbnailBytes);
      
      print('📏 Thumbnail size: ${thumbnailBytes.length} bytes (original: ${bytes.length} bytes)');
      
      return base64Thumbnail;
    } catch (e) {
      print('⚠️ Failed to generate thumbnail: $e');
      // Fallback: use original image (will be larger)
      final bytes = await imageFile.readAsBytes();
      return base64Encode(bytes);
    }
  }

  /// Tampilkan dialog permission denied
  void _showPermissionDeniedDialog(String permissionName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Diperlukan'),
        content: Text(
          'Aplikasi memerlukan akses $permissionName untuk mengambil foto. '
          'Silakan berikan izin di pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              PermissionHelper.openSettings();
            },
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
  }

  /// Tampilkan snackbar message
  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  @override
  void dispose() {
    // Clear WebView saat keluar
    if (_isInitialized) {
      _controller.loadRequest(Uri.parse('about:blank'));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isInitialized
          ? Stack(
              children: [
                // WebView - fullscreen
                Positioned.fill(
                  child: WebViewWidget(controller: _controller),
                ),
                
                // Loading indicator
                if (_isLoading)
                  const Positioned.fill(
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                
                // Floating header di atas WebView
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Theme.of(context).colorScheme.inversePrimary,
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                        child: Row(
                          children: [
                            // Back button
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              onPressed: () => Navigator.pop(context),
                              tooltip: 'Back',
                            ),
                            
                            // Title
                            Expanded(
                              child: Text(
                                widget.chatTitle,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            
                            // Refresh button
                            IconButton(
                              icon: const Icon(Icons.refresh),
                              onPressed: () => _controller.reload(),
                              tooltip: 'Refresh',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : const Center(
              child: CircularProgressIndicator(),
            ),
    );
  }
}
