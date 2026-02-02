import 'package:flutter/material.dart';
import '../services/token_service.dart';
import '../services/url_service.dart';
import '../models/chat_item.dart';
import 'chat_screen.dart';

/// Screen untuk input dan set access token & base URL
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  final TokenService _tokenService = TokenService();
  final UrlService _urlService = UrlService();
  bool _isLoading = false;

  // Daftar chat items
  final List<ChatItem> _chatItems = [
    ChatItem(
      id: '1',
      title: 'Chat As Supre',
      description: 'Chat dengan Zenklot sebagai Supre',
      queryParams: {'user_id': 'supre'},
    ),
    ChatItem(
      id: '2',
      title: 'Chat As Asep',
      description: 'Chat dengan Zenklot sebagai Asep',
      queryParams: {'user_id': 'asep'},
    ),
    ChatItem(
      id: '3',
      title: 'Chat As Gobang',
      description: 'Chat dengan Zenklot sebagai Gobang',
      queryParams: {'user_id': 'gobang'},
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  /// Load token dan URL yang sudah tersimpan
  Future<void> _loadData() async {
    final token = await _tokenService.getToken();
    final url = await _urlService.getUrl();
    
    if (mounted) {
      setState(() {
        if (token != null) _tokenController.text = token;
        if (url != null) _urlController.text = url;
      });
    }
  }

  /// Simpan token dan URL
  Future<void> _saveData() async {
    final token = _tokenController.text.trim();
    final url = _urlController.text.trim();
    
    if (token.isEmpty) {
      _showMessage('Token tidak boleh kosong', isError: true);
      return;
    }

    if (url.isEmpty) {
      _showMessage('URL tidak boleh kosong', isError: true);
      return;
    }

    // Validasi URL format
    if (!_isValidUrl(url)) {
      _showMessage('Format URL tidak valid', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _tokenService.saveToken(token);
      await _urlService.saveUrl(url);
      
      if (mounted) {
        _showMessage('Token dan URL berhasil disimpan');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal menyimpan data: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Validasi URL
  bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  /// Navigate ke chat screen dengan URL
  Future<void> _openChat(ChatItem chatItem) async {
    final baseUrl = await _urlService.getUrl();
    
    if (baseUrl == null || baseUrl.isEmpty) {
      _showMessage('Silakan set URL terlebih dahulu', isError: true);
      return;
    }

    final fullUrl = chatItem.buildUrl(baseUrl);
    print('Full URL: $fullUrl');
    
    if (mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            chatUrl: fullUrl,
            chatTitle: chatItem.title,
          ),
        ),
      );
    }
  }

  /// Tampilkan snackbar message
  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            
            // Icon
            Icon(
              Icons.settings,
              size: 60,
              color: Theme.of(context).colorScheme.primary,
            ),
            
            const SizedBox(height: 20),
            
            // Title
            const Text(
              'Konfigurasi',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 30),
            
            // URL input
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                labelText: 'Base WebView URL',
                hintText: 'https://example.com/chat',
                prefixIcon: const Icon(Icons.link),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              enabled: !_isLoading,
              keyboardType: TextInputType.url,
            ),
            
            const SizedBox(height: 16),
            
            // Token input
            TextField(
              controller: _tokenController,
              decoration: InputDecoration(
                labelText: 'Access Token',
                hintText: 'Masukkan access token',
                prefixIcon: const Icon(Icons.lock),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              maxLines: 3,
              enabled: !_isLoading,
            ),
            
            const SizedBox(height: 20),
            
            // Save button
            ElevatedButton(
              onPressed: _isLoading ? null : _saveData,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Simpan Konfigurasi',
                      style: TextStyle(fontSize: 16),
                    ),
            ),
            
            const SizedBox(height: 30),
            
            // Divider
            const Divider(),
            
            const SizedBox(height: 10),
            
            // Chat list title
            const Text(
              'Pilih Chat',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Chat list
            ...(_chatItems.map((chatItem) => _buildChatCard(chatItem))),
          ],
        ),
      ),
    );
  }

  /// Build chat card
  Widget _buildChatCard(ChatItem chatItem) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _openChat(chatItem),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: Theme.of(context).colorScheme.primary,
                  size: 28,
                ),
              ),
              
              const SizedBox(width: 16),
              
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chatItem.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      chatItem.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Arrow icon
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
