import 'dart:io';

class DownloadFileResolver {
  DownloadFileResolver._();

  static const _mediaExtensions = {
    '.mp4',
    '.mkv',
    '.webm',
    '.mov',
    '.m4a',
    '.mp3',
    '.aac',
    '.opus',
  };

  static Future<String?> resolve({
    required String outputDirectory,
    required String title,
    String? reportedPath,
  }) async {
    if (reportedPath != null &&
        !reportedPath.contains('%(') &&
        await File(reportedPath).exists()) {
      return reportedPath;
    }

    final dir = Directory(outputDirectory);
    if (!await dir.exists()) {
      return null;
    }

    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is! File) {
        continue;
      }
      if (!_isMediaFile(entity.path)) {
        continue;
      }
      if (entity.path.contains('.part') || entity.path.endsWith('.ytdl')) {
        continue;
      }
      files.add(entity);
    }

    if (files.isEmpty) {
      return null;
    }

    final normalizedTitle = _normalize(title);
    if (normalizedTitle.isNotEmpty) {
      for (final file in files) {
        final name = _normalize(file.uri.pathSegments.last);
        if (name.contains(normalizedTitle) || normalizedTitle.contains(name)) {
          return file.path;
        }
      }
    }

    files.sort(
      (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
    );
    return files.first.path;
  }

  static bool _isMediaFile(String path) {
    final lower = path.toLowerCase();
    return _mediaExtensions.any(lower.endsWith);
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\u4e00-\u9fff]+'), '');
  }
}
