import 'platform_download_config.dart';
import 'url_parser.dart';

class YtDlpOptions {
  YtDlpOptions._();

  static Map<String, String> forInfo({
    required String url,
    String? cookiesPath,
  }) {
    return _build(url: url, cookiesPath: cookiesPath, isAudio: false);
  }

  static Map<String?, String?> forDownload({
    required String url,
    required bool isAudio,
    String? cookiesPath,
    Map<String?, String?>? existing,
  }) {
    final base = _build(
      url: url,
      cookiesPath: cookiesPath,
      isAudio: isAudio,
    );
    return {
      ...?existing,
      ...base,
    };
  }

  static Map<String, String> _build({
    required String url,
    String? cookiesPath,
    required bool isAudio,
  }) {
    final options = <String, String>{
      ...PlatformDownloadConfig.optionsForUrl(url),
    };

    if (cookiesPath != null && cookiesPath.isNotEmpty) {
      options['--cookies'] = cookiesPath;
    }

    if (!isAudio) {
      options['--merge-output-format'] = 'mp4';
      options['--remux-video'] = 'mp4';
    }

    if (UrlParser.isYoutubeUrl(url) && !options.containsKey('--cookies')) {
      _mergeExtractorArg(
        options,
        'youtube:player_client=android,web;player_skip=webpage,configs',
      );
    } else if (UrlParser.isTwitterUrl(url)) {
      _mergeExtractorArg(options, 'twitter:api=syndication');
    }

    return options;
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

  static bool isXAuthRelatedError(String error) {
    final lower = error.toLowerCase();
    return isCookieRelatedError(error) ||
        lower.contains('private') ||
        lower.contains('restricted') ||
        lower.contains('not available') ||
        lower.contains('authenticate') ||
        lower.contains('authorized') ||
        lower.contains('age-gate') ||
        lower.contains('sensitive');
  }
}