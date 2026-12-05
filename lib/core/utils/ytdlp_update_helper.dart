import 'package:extractor/extractor.dart';

class YtDlpUpdateHelper {
  YtDlpUpdateHelper._();

  static String formatResult(UpdateResult result) {
    if (result.status == OperationStatus.success) {
      final hint = result.errorMessage?.toLowerCase() ?? '';
      if (hint.contains('already up to date')) {
        final version = result.version?.trim();
        if (version != null && version.isNotEmpty) {
          return '已是最新版本 ($version)';
        }
        return '已是最新版本';
      }

      final version = result.version?.trim();
      if (version != null && version.isNotEmpty) {
        return '更新成功: $version';
      }
      return '更新成功';
    }

    return userUpdateError(result.errorMessage ?? '未知错误');
  }

  static String userUpdateError(String raw) {
    final lower = raw.toLowerCase();

    if (lower.contains('rate limit') ||
        lower.contains('403') ||
        lower.contains('api limit')) {
      return '无法连接 GitHub 更新源（可能被限流或网络受限），请稍后重试';
    }

    if (lower.contains('unable to obtain version') ||
        lower.contains('version info')) {
      return '无法获取 yt-dlp 版本信息，请检查网络或稍后重试';
    }

    if (lower.contains('network') ||
        lower.contains('unable to resolve') ||
        lower.contains('timeout') ||
        lower.contains('connection') ||
        lower.contains('failed to connect')) {
      return '网络连接失败，请检查网络后重试';
    }

    if (lower.contains('initialize') ||
        lower.contains('not initialized') ||
        lower.contains('init')) {
      return '下载引擎未就绪，请重启应用后重试';
    }

    if (lower.contains('storage') || lower.contains('space')) {
      return '存储空间不足，无法下载更新';
    }

    if (raw == 'Update failed' || raw == 'Unknown update error') {
      return '检查更新失败，请确认网络可访问 GitHub 后重试';
    }

    return '更新失败: $raw';
  }
}
