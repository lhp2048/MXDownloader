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
    return normalizeUrl(url);
  }

  /// 去掉常见追踪参数，便于短链站点解析。
  static String normalizeUrl(String url) {
    var normalized = url.trim();
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme) {
      return normalized;
    }

    const stripKeys = {
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_term',
      'utm_content',
      'share_source',
      'share_medium',
      'from',
      'spm_id_from',
      'receiver_id',
      'mid',
    };

    final kept = <String, String>{};
    uri.queryParameters.forEach((key, value) {
      if (!stripKeys.contains(key)) {
        kept[key] = value;
      }
    });

    final rebuilt = Uri(
      scheme: uri.scheme,
      userInfo: uri.userInfo.isEmpty ? null : uri.userInfo,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
      queryParameters: kept.isEmpty ? null : kept,
      fragment: uri.fragment.isEmpty ? null : uri.fragment,
    );
    return rebuilt.toString();
  }

  static bool looksLikeVideoUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    const hosts = [
      'youtube.com',
      'youtu.be',
      'x.com',
      'twitter.com',
      'tiktok.com',
      'douyin.com',
      'iesdouyin.com',
      'instagram.com',
      'instagr.am',
      'facebook.com',
      'vimeo.com',
      'bilibili.com',
      'b23.tv',
    ];
    return hosts.any((host) => lower.contains(host));
  }

  static bool isTwitterUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    return lower.contains('x.com') || lower.contains('twitter.com');
  }

  static bool isYoutubeUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    return lower.contains('youtube.com') || lower.contains('youtu.be');
  }

  static bool isBilibiliUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    return lower.contains('bilibili.com') ||
        lower.contains('b23.tv') ||
        lower.contains('bilivideo.com');
  }

  static bool isDouyinUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    return lower.contains('douyin.com') ||
        lower.contains('iesdouyin.com') ||
        lower.contains('douyinpic.com');
  }

  static bool isTikTokUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    return lower.contains('tiktok.com') ||
        lower.contains('tiktokv.com') ||
        lower.contains('tiktokcdn.com');
  }

  static bool isInstagramUrl(String url) {
    final lower = normalizeUrl(url).toLowerCase();
    return lower.contains('instagram.com') || lower.contains('instagr.am');
  }
}