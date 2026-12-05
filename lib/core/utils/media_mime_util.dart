/// 根据扩展名推断 MIME，供系统 Intent 调起对应播放器。
String? mimeTypeFromPath(String path) {
  final dot = path.lastIndexOf('.');
  if (dot < 0 || dot >= path.length - 1) {
    return null;
  }

  switch (path.substring(dot + 1).toLowerCase()) {
    case 'mp4':
    case 'm4v':
    case 'mpg4':
      return 'video/mp4';
    case 'webm':
      return 'video/webm';
    case 'mkv':
      return 'video/x-matroska';
    case 'mov':
      return 'video/quicktime';
    case '3gp':
      return 'video/3gpp';
    case 'avi':
      return 'video/x-msvideo';
    case 'mpeg':
    case 'mpg':
    case 'mpe':
      return 'video/mpeg';
    case 'mp3':
      return 'audio/mpeg';
    case 'm4a':
    case 'aac':
      return 'audio/mp4';
    case 'opus':
      return 'audio/opus';
    case 'ogg':
      return 'audio/ogg';
    case 'wav':
      return 'audio/wav';
    case 'flac':
      return 'audio/flac';
    default:
      return null;
  }
}

bool isMediaFile(String path) {
  final mime = mimeTypeFromPath(path);
  return mime != null && (mime.startsWith('video/') || mime.startsWith('audio/'));
}

bool isVideoFile(String path) {
  return mimeTypeFromPath(path)?.startsWith('video/') ?? false;
}

bool isAudioFile(String path) {
  return mimeTypeFromPath(path)?.startsWith('audio/') ?? false;
}
