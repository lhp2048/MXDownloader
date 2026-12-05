import '../utils/url_parser.dart';

class YtDlpOptions {
  YtDlpOptions._();

  static Map<String, String> forInfo({
    required String url,
    String? cookiesPath,
  }) {
    final options = <String, String>{};

    if (cookiesPath != null && cookiesPath.isNotEmpty) {
      options['--cookies'] = cookiesPath;
    }

    if (UrlParser.isYoutubeUrl(url) && !options.containsKey('--cookies')) {
      options['--extractor-args'] =
          'youtube:player_client=android,web;player_skip=webpage,configs';
    } else if (UrlParser.isTwitterUrl(url)) {
      options['--extractor-args'] = 'twitter:api=syndication';
    }

    return options;
  }

  static Map<String?, String?> forDownload({
    required String url,
    required bool isAudio,
    String? cookiesPath,
    Map<String?, String?>? existing,
  }) {
    final base = _baseOptions(
      url: url,
      cookiesPath: cookiesPath,
      isAudio: isAudio,
    );
    return {
      ...?existing,
      ...base,
    };
  }

  static Map<String, String> _baseOptions({
    required String url,
    String? cookiesPath,
    required bool isAudio,
  }) {
    final options = <String, String>{};

    if (cookiesPath != null && cookiesPath.isNotEmpty) {
      options['--cookies'] = cookiesPath;
    }

    if (!isAudio) {
      options['--merge-output-format'] = 'mp4';
      options['--remux-video'] = 'mp4';
    }

    if (UrlParser.isYoutubeUrl(url)) {
      if (!options.containsKey('--cookies')) {
        options['--extractor-args'] =
            'youtube:player_client=android,web;player_skip=webpage,configs';
      }
    } else if (UrlParser.isTwitterUrl(url)) {
      options['--extractor-args'] = 'twitter:api=syndication';
    }

    return options;
  }

  static bool isCookieRelatedError(String error) {
    final lower = error.toLowerCase();
    return lower.contains('cookie') ||
        lower.contains('sign in') ||
        lower.contains('login') ||
        lower.contains('bot') ||
        lower.contains('confirm your age') ||
        lower.contains('private video') ||
        lower.contains('members-only');
  }
}
