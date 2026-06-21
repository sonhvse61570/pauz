import 'dart:convert';

class SnapshotLink {
  const SnapshotLink({required this.label, required this.url});
  final String label;
  final String url;

  @override
  bool operator ==(Object other) =>
      other is SnapshotLink && other.label == label && other.url == url;

  @override
  int get hashCode => Object.hash(label, url);
}

String encodeTags(List<String> tags) => jsonEncode(tags);

List<String> decodeTags(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return [];
    return decoded.whereType<String>().toList();
  } catch (_) {
    return [];
  }
}

String encodeLinks(List<SnapshotLink> links) => jsonEncode([
  for (final l in links) {'label': l.label, 'url': l.url},
]);

List<SnapshotLink> decodeLinks(String json) {
  try {
    final decoded = jsonDecode(json);
    if (decoded is! List) return [];
    return [
      for (final item in decoded)
        if (item is Map && item['label'] is String && item['url'] is String)
          SnapshotLink(
            label: item['label'] as String,
            url: item['url'] as String,
          ),
    ];
  } catch (_) {
    return [];
  }
}
