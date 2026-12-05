import 'dart:io';

import 'package:gal/gal.dart';

class GalleryService {
  GalleryService._();

  static final GalleryService instance = GalleryService._();

  static const _videoExtensions = {
    '.mp4',
    '.mkv',
    '.webm',
    '.mov',
    '.m4v',
    '.3gp',
  };

  bool isVideoFile(String filePath) {
    final lower = filePath.toLowerCase();
    return _videoExtensions.any(lower.endsWith);
  }

  Future<GallerySaveResult> saveMedia(String filePath) async {
    if (!Platform.isAndroid) {
      return GallerySaveResult(
        success: false,
        message: '仅支持 Android',
      );
    }

    final file = File(filePath);
    if (!await file.exists()) {
      return GallerySaveResult(
        success: false,
        message: '文件不存在',
      );
    }

    if (!isVideoFile(filePath)) {
      return GallerySaveResult(
        success: false,
        message: '非视频文件，跳过相册保存',
      );
    }

    try {
      if (!await Gal.hasAccess(toAlbum: true)) {
        final granted = await Gal.requestAccess(toAlbum: true);
        if (!granted) {
          return GallerySaveResult(
            success: false,
            message: '未授予相册权限，视频已保存到下载目录',
          );
        }
      }

      await Gal.putVideo(filePath, album: 'MXDownloader');

      return GallerySaveResult(
        success: true,
        message: '已保存到相册 MXDownloader',
      );
    } on GalException catch (e) {
      return GallerySaveResult(
        success: false,
        message: '保存相册失败: ${e.type.message}',
      );
    } catch (e) {
      return GallerySaveResult(
        success: false,
        message: '保存相册失败: $e',
      );
    }
  }
}

class GallerySaveResult {
  GallerySaveResult({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}
