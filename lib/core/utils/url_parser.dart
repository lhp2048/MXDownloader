class UrlParser {
  UrlParser._();

  static final _urlRegex = RegExp(
    r'https?://[^\s<>"{}|\\^`\[\]]+',
    caseSensitive: false,
  );

  static String? extractUrl(String? text) {
    if (text == null || text.trim().isEmpty) {
      return null;
    }

    final match = _urlRegex.firstMatch(text.trim());
    if (match == null) {
      return null;
    }

    var url = match.group(0)!;
    while (url.endsWith('.') ||
        url.endsWith(',') ||
        url.endsWith(')') ||
        url.endsWith(']')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  static bool looksLikeVideoUrl(String url) {
    final lower = url.toLowerCase();
    const hosts = [
      'youtube.com',
      'youtu.be',
      'x.com',
      'twitter.com',
      'tiktok.com',
      'instagram.com',
      'facebook.com',
      'vimeo.com',
      'bilibili.com',
    ];
    return hosts.any((host) => lower.contains(host));
  }

  static bool isTwitterUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('x.com') || lower.contains('twitter.com');
  }

  static bool isYoutubeUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('youtube.com') || lower.contains('youtu.be');
  }
}
