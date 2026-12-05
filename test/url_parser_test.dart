import 'package:flutter_test/flutter_test.dart';
import 'package:mx_downloader/core/utils/url_parser.dart';

void main() {
  test('extractUrl finds https link in shared text', () {
    const text = 'Check this https://www.youtube.com/watch?v=abc123 out';
    expect(UrlParser.extractUrl(text), 'https://www.youtube.com/watch?v=abc123');
  });

  test('extractUrl returns null for empty input', () {
    expect(UrlParser.extractUrl(null), isNull);
    expect(UrlParser.extractUrl(''), isNull);
  });

  test('isTwitterUrl detects X and Twitter hosts', () {
    expect(
      UrlParser.isTwitterUrl('https://x.com/user/status/1'),
      isTrue,
    );
    expect(
      UrlParser.isTwitterUrl('https://twitter.com/user/status/1'),
      isTrue,
    );
    expect(
      UrlParser.isTwitterUrl('https://youtube.com/watch?v=1'),
      isFalse,
    );
  });
}
