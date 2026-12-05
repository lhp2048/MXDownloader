import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/download_history_item.dart';
import '../../core/services/gallery_service.dart';
import '../../core/utils/media_mime_util.dart';
import '../../core/utils/open_media_helper.dart';
import '../../providers/app_providers.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  String _formatSize(int bytes) {
    if (bytes <= 0) {
      return '未知大小';
    }
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _openFile(
    BuildContext context,
    String path, {
    String? title,
  }) async {
    await openMediaFile(context, path: path, title: title);
  }

  Future<void> _shareFile(BuildContext context, String path) async {
    final file = File(path);
    if (!await file.exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('文件不存在，无法分享')),
        );
      }
      return;
    }

    await Share.shareXFiles([XFile(path)]);
  }

  Future<void> _saveToGallery(BuildContext context, String path) async {
    final result = await GalleryService.instance.saveMedia(path);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
    }
  }

  Future<void> _deleteItem(
    WidgetRef ref,
    BuildContext context,
    DownloadHistoryItem item,
  ) async {
    final fileExists = await File(item.filePath).exists();
    if (!context.mounted) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(fileExists ? '删除记录' : '移除记录'),
        content: Text(
          fileExists
              ? '确定删除「${item.title}」吗？\n'
                  '下载目录中的文件将被删除（不会删除相册中的副本）。'
              : '文件已不存在，仅移除这条历史记录。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(fileExists ? '删除' : '移除'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    if (fileExists) {
      await File(item.filePath).delete();
    }

    final storage = ref.read(storageServiceProvider);
    await storage.removeHistoryItem(item.id);
    ref.invalidate(downloadHistoryProvider);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fileExists ? '已删除' : '已移除记录')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(downloadHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('下载历史'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(downloadHistoryProvider),
          ),
        ],
      ),
      body: history.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.folder_open, size: 64),
                  SizedBox(height: 16),
                  Text('暂无下载历史'),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              final exists = File(item.filePath).existsSync();
              final isVideo = mimeTypeFromPath(item.filePath)?.startsWith('video/') ?? false;

              return Card(
                child: ListTile(
                  onTap: exists
                      ? () => _openFile(
                            context,
                            item.filePath,
                            title: item.title,
                          )
                      : null,
                  leading: Icon(
                    exists
                        ? (isVideo
                            ? Icons.video_file
                            : (mimeTypeFromPath(item.filePath)
                                    ?.startsWith('audio/') ??
                                false
                                ? Icons.audio_file
                                : Icons.insert_drive_file))
                        : Icons.warning_amber,
                    color: exists ? null : Colors.orange,
                  ),
                  title: Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${item.formatLabel} · ${_formatSize(item.fileSizeBytes)}\n'
                    '${DateFormat('yyyy-MM-dd HH:mm').format(item.downloadedAt)}'
                    '${exists ? '' : '\n文件不存在'}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      switch (value) {
                        case 'open':
                          await _openFile(
                            context,
                            item.filePath,
                            title: item.title,
                          );
                        case 'share':
                          await _shareFile(context, item.filePath);
                        case 'gallery':
                          await _saveToGallery(context, item.filePath);
                        case 'delete':
                          await _deleteItem(ref, context, item);
                      }
                    },
                    itemBuilder: (context) {
                      if (!exists) {
                        return const [
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('移除记录'),
                          ),
                        ];
                      }

                      return [
                        const PopupMenuItem(
                          value: 'open',
                          child: Text('打开'),
                        ),
                        const PopupMenuItem(
                          value: 'share',
                          child: Text('分享'),
                        ),
                        if (GalleryService.instance.isVideoFile(item.filePath))
                          const PopupMenuItem(
                            value: 'gallery',
                            child: Text('保存到相册'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('删除'),
                        ),
                      ];
                    },
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }
}
