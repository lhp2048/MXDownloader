import 'yt_dlp_options.dart';

class ErrorMessageHelper {
  ErrorMessageHelper._();

  static String userMessage(String raw) {
    if (YtDlpOptions.isCookieRelatedError(raw)) {
      return 'YouTube 检测到未登录或机器人验证，需要先在应用内登录 YouTube 账号。';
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
