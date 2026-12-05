import 'platform_download_config.dart';
import 'url_parser.dart';
import 'yt_dlp_options.dart';

class ErrorMessageHelper {
  ErrorMessageHelper._();

  static String userMessage(String raw, {String? url}) {
    final normalizedUrl = url != null ? UrlParser.normalizeUrl(url) : null;

    if (normalizedUrl != null &&
        UrlParser.isYoutubeUrl(normalizedUrl) &&
        YtDlpOptions.isCookieRelatedError(raw)) {
      return 'YouTube 检测到未登录或机器人验证，需要先在应用内登录 YouTube 账号。';
    }

    if (normalizedUrl != null) {
      final platform = PlatformDownloadConfig.detect(normalizedUrl);
      if (platform != null &&
          PlatformDownloadConfig.isAuthRelatedError(normalizedUrl, raw)) {
        return '${PlatformDownloadConfig.authHintTitle(platform)}：'
            '请在设置中登录该平台并保存 Cookies，然后更新 yt-dlp 后重试。';
      }
    }

    if (YtDlpOptions.isCookieRelatedError(raw) && normalizedUrl == null) {
      return '需要登录或 Cookie，请在设置中登录对应平台后重试。';
    }

    final ytDlpError = _extractYtDlpError(raw);
    if (ytDlpError != null) {
      return ytDlpError;
    }

    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }

    if (raw.length > 180) {
      return '${raw.substring(0, 180)}...';
    }

    return raw;
  }

  static String? _extractYtDlpError(String raw) {
    final match = RegExp(r'ERROR:\s*(.+?)(?:\\n|\n|$)').firstMatch(raw);
    if (match != null) {
      var message = match.group(1)!.trim();
      if (message.length > 160) {
        message = '${message.substring(0, 160)}...';
      }
      return message;
    }
    return null;
  }
}
