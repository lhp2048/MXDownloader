import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';

import '../../features/player/media_player_args.dart';
import 'media_mime_util.dart';

/// 优先应用内播放；非音视频则调起系统 App。
Future<void> openMediaFile(
  BuildContext context, {
  required String path,
  String? title,
}) async {
  if (!await File(path).exists()) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('文件不存在，可能已被移动或删除')),
      );
    }
    return;
  }

  if (isMediaFile(path)) {
    if (context.mounted) {
      await context.push(
        '/player',
        extra: MediaPlayerArgs(filePath: path, title: title),
      );
    }
    return;
  }

  if (!context.mounted) {
    return;
  }
  await openWithExternalApp(context, path);
}

Future<void> openWithExternalApp(BuildContext context, String path) async {
  final mimeType = mimeTypeFromPath(path);
  final result = await OpenFilex.open(path, type: mimeType);
  if (result.type != ResultType.done && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('无法打开文件: ${result.message}')),
    );
  }
}
