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

  test('normalizeUrl strips tracking query parameters', () {
    expect(
      UrlParser.normalizeUrl(
        'https://www.bilibili.com/video/BV1xx?spm_id_from=xxx',
      ),
      'https://www.bilibili.com/video/BV1xx',
    );
  });

  test('detects bilibili douyin tiktok instagram hosts', () {
    expect(
      UrlParser.isBilibiliUrl('https://www.bilibili.com/video/BV1'),
      isTrue,
    );
    expect(
      UrlParser.isDouyinUrl('https://www.douyin.com/video/7123'),
      isTrue,
    );
    expect(
      UrlParser.isTikTokUrl('https://www.tiktok.com/@u/video/1'),
      isTrue,
    );
    expect(
      UrlParser.isInstagramUrl('https://www.instagram.com/reel/abc/'),
      isTrue,
    );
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
