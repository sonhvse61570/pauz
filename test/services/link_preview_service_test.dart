import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/services/link_preview_service.dart';

void main() {
  group('parseHtmlTitle', () {
    test('extracts and trims the <title>', () {
      expect(
        parseHtmlTitle(
          '<html><head><title>  Hello PR #42  </title></head></html>',
        ),
        'Hello PR #42',
      );
    });
    test('is case-insensitive and handles attributes/newlines', () {
      expect(parseHtmlTitle('<TITLE\n>Ticket</TITLE>'), 'Ticket');
    });
    test('returns null when no title', () {
      expect(parseHtmlTitle('<html><head></head></html>'), isNull);
    });
    test('returns null for empty title', () {
      expect(parseHtmlTitle('<title>   </title>'), isNull);
    });
  });

  group('HttpLinkPreviewService', () {
    test('non-http scheme returns null without fetching', () async {
      final svc = HttpLinkPreviewService();
      expect(await svc.fetchTitle(Uri.parse('mailto:a@b.c')), isNull);
    });
  });

  group('FakeLinkPreviewService', () {
    test('returns the preset title', () async {
      expect(
        await FakeLinkPreviewService('X').fetchTitle(Uri.parse('https://x')),
        'X',
      );
    });
  });
}
