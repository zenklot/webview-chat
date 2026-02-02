/// Model untuk chat item
class ChatItem {
  final String id;
  final String title;
  final String description;
  final Map<String, String> queryParams;

  ChatItem({
    required this.id,
    required this.title,
    required this.description,
    required this.queryParams,
  });

  /// Build URL dengan query params
  String buildUrl(String baseUrl) {
    if (queryParams.isEmpty) {
      return baseUrl;
    }

    final uri = Uri.parse(baseUrl);
    final newUri = uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        ...queryParams,
      },
    );
    return newUri.toString();
  }
}
