import 'dart:async';

import 'package:http/http.dart' as http;

/// Extracts the trimmed contents of the first `<title>` tag, or null.
String? parseHtmlTitle(String html) {
  final match = RegExp(
    r'<title[^>]*>(.*?)</title>',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(html);
  if (match == null) return null;
  final title = match.group(1)?.trim() ?? '';
  return title.isEmpty ? null : title;
}

/// Fetches a human-readable title for a pasted reference URL.
abstract class LinkPreviewService {
  Future<String?> fetchTitle(Uri uri);
}

/// Real implementation: a short-timeout GET, parsing the HTML `<title>`.
/// Only http/https are fetched; anything else (or any failure) returns null.
class HttpLinkPreviewService implements LinkPreviewService {
  HttpLinkPreviewService({
    http.Client? client,
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  @override
  Future<String?> fetchTitle(Uri uri) async {
    if (uri.scheme != 'http' && uri.scheme != 'https') return null;
    try {
      final res = await _client.get(uri).timeout(timeout);
      if (res.statusCode != 200) return null;
      return parseHtmlTitle(res.body);
    } catch (_) {
      return null;
    }
  }
}

/// Test double — returns a preset title regardless of the URL.
class FakeLinkPreviewService implements LinkPreviewService {
  FakeLinkPreviewService(this.title);
  final String? title;
  @override
  Future<String?> fetchTitle(Uri uri) async => title;
}
