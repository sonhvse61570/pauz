import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/converters.dart';

void main() {
  test('tags round-trip', () {
    const tags = ['iOS', 'Backend'];
    expect(decodeTags(encodeTags(tags)), tags);
  });

  test('empty tags', () {
    expect(decodeTags(encodeTags([])), isEmpty);
  });

  test('malformed tags JSON falls back to empty', () {
    expect(decodeTags('not json'), isEmpty);
    expect(decodeTags('{"a":1}'), isEmpty);
  });

  test('links round-trip', () {
    const links = [SnapshotLink(label: 'PR', url: 'https://x/1')];
    final out = decodeLinks(encodeLinks(links));
    expect(out, links);
  });

  test('malformed links JSON falls back to empty', () {
    expect(decodeLinks('oops'), isEmpty);
  });
}
