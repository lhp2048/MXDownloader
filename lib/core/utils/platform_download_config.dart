import 'url_parser.dart';

enum VideoPlatform {
  bilibili,
  douyin,
  tiktok,
  instagram,
}

class PlatformDownloadConfig {
  PlatformDownloadConfig._();

  static const _mobileChromeUa =
      'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static VideoPlatform? detect(String url) {
    if (UrlParser.isBilibiliUrl(url)) {
      return VideoPlatform.bilibili;
    }
    if (UrlParser.isDouyinUrl(url)) {
      return VideoPlatform.douyin;
    }
    if (UrlParser.isTikTokUrl(url)) {
      return VideoPlatform.tiktok;
    }
    if (UrlParser.isInstagramUrl(url)) {
      return VideoPlatform.instagram;
    }
    return null;
  }

  static Map<String, String> optionsForUrl(String url) {
    final platform = detect(url);
    if (platform == null) {
      return const {};
    }

    final options = <String, String>{
      '--user-agent': _mobileChromeUa,
      '--retries': '10',
      '--fragment-retries': '10',
      '--socket-timeout': '30',
    };

    switch (platform) {
      case VideoPlatform.bilibili:
        options['--referer'] = 'https://www.bilibili.com';
        _mergeExtractorArg(options, 'bilibili:prefer_multi_flv=1');
      case VideoPlatform.douyin:
        options['--referer'] = 'https://www.douyin.com';
      case VideoPlatform.tiktok:
        options['--referer'] = 'https://www.tiktok.com';
      case VideoPlatform.instagram:
        options['--referer'] = 'https://www.instagram.com';
    }

    return options;
  }

  static String? videoFormatForUrl(String url) {
    final platform = detect(url);
    if (platform == null) {
      return null;
    }
    return 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/'
        'bestvideo+bestaudio/best[ext=mp4]/best';
  }

  static bool isAuthRelatedError(String url, String error) {
    final lower = error.toLowerCase();
    final generic = lower.contains('login') ||
        lower.contains('cookie') ||
        lower.contains('sign in') ||
        lower.contains('private') ||
        lower.contains('restricted') ||
        lower.contains('not available') ||
        lower.contains('authorized') ||
        lower.contains('premium') ||
        lower.contains('members');

    final platform = detect(url);
    if (platform == null) {
      return generic;
    }

    switch (platform) {
      case VideoPlatform.bilibili:
        return generic ||
            lower.contains('sessdata') ||
            lower.contains('大会员') ||
            lower.contains('地区');
      case VideoPlatform.douyin:
        return generic ||
            lower.contains('captcha') ||
            lower.contains('verify') ||
            lower.contains('iesdouyin');
      case VideoPlatform.tiktok:
        return generic ||
            lower.contains('captcha') ||
            lower.contains('verify');
      case VideoPlatform.instagram:
        return generic ||
            lower.contains('rate-limit') ||
            lower.contains('csrf') ||
            lower.contains('login required');
    }
  }

  static String authHintTitle(VideoPlatform platform) {
    return switch (platform) {
      VideoPlatform.bilibili => 'B 站可能需要登录',
      VideoPlatform.douyin => '抖音可能需要登录',
      VideoPlatform.tiktok => 'TikTok 可能需要登录',
      VideoPlatform.instagram => 'Instagram 需要登录',
    };
  }

  static String loginRoute(VideoPlatform platform) {
    return switch (platform) {
      VideoPlatform.bilibili => '/platform-login?platform=bilibili',
      VideoPlatform.douyin => '/platform-login?platform=douyin',
      VideoPlatform.tiktok => '/platform-login?platform=tiktok',
      VideoPlatform.instagram => '/platform-login?platform=instagram',
    };
  }

  static String loginLabel(VideoPlatform platform) {
    return switch (platform) {
      VideoPlatform.bilibili => '应用内登录 B 站',
      VideoPlatform.douyin => '应用内登录抖音',
      VideoPlatform.tiktok => '应用内登录 TikTok',
      VideoPlatform.instagram => '应用内登录 Instagram',
    };
  }

  static void _mergeExtractorArg(Map<String, String> options, String fragment) {
    final key = '--extractor-args';
    final existing = options[key];
    if (existing == null || existing.isEmpty) {
      options[key] = fragment;
      return;
    }
    final prefix = fragment.split(':').first;
    if (existing.contains('$prefix:')) {
      return;
    }
    options[key] = '$existing;$fragment';
  }
}