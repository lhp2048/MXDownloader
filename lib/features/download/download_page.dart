import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/download_task.dart';
import '../../providers/app_providers.dart';

class DownloadPage extends ConsumerWidget {
  const DownloadPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(downloadTasksProvider);
    final manager = ref.watch(downloadManagerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('下载中'),
      ),
      body: tasksAsync.when(
        data: (tasks) {
          final activeTasks = tasks
              .where(
                (task) =>
                    task.status == DownloadTaskStatus.pending ||
                    task.status == DownloadTaskStatus.downloading,
              )
              .toList();

          if (activeTasks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.download_outlined, size: 64),
                  SizedBox(height: 16),
                  Text('暂无下载任务'),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeTasks.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final task = activeTasks[index];
              return _TaskCard(
                task: task,
                onCancel: task.status == DownloadTaskStatus.downloading ||
                        task.status == DownloadTaskStatus.pending
                    ? () => manager.cancelTask(task.id)
                    : null,
              );
            },
          );
        },
        loading: () {
          final activeTasks = manager.tasks
              .where(
                (task) =>
                    task.status == DownloadTaskStatus.pending ||
                    task.status == DownloadTaskStatus.downloading,
              )
              .toList();
          if (activeTasks.isEmpty) {
            return const Center(child: Text('暂无下载任务'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeTasks.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final task = activeTasks[index];
              return _TaskCard(task: task);
            },
          );
        },
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    this.onCancel,
  });

  final DownloadTask task;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final statusText = switch (task.status) {
      DownloadTaskStatus.pending => '等待中',
      DownloadTaskStatus.downloading => '下载中',
      DownloadTaskStatus.completed => '已完成',
      DownloadTaskStatus.failed => '失败',
      DownloadTaskStatus.cancelled => '已取消',
    };

    final statusColor = switch (task.status) {
      DownloadTaskStatus.completed => Colors.green,
      DownloadTaskStatus.failed => Colors.red,
      DownloadTaskStatus.cancelled => Colors.grey,
      _ => Theme.of(context).colorScheme.primary,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.title,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text('格式: ${task.formatLabel}'),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: statusColor),
                const SizedBox(width: 6),
                Text(statusText),
                if (task.status == DownloadTaskStatus.downloading &&
                    task.etaSeconds > 0) ...[
                  const SizedBox(width: 12),
                  Text('剩余 ${task.etaSeconds}s'),
                ],
              ],
            ),
            if (task.status == DownloadTaskStatus.downloading ||
                task.status == DownloadTaskStatus.pending) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(value: task.progress / 100),
              const SizedBox(height: 4),
              Text('${task.progress.toStringAsFixed(1)}%'),
            ],
            if (task.error != null) ...[
              const SizedBox(height: 8),
              Text(
                task.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (onCancel != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('取消下载'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
