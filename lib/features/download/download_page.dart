import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/download_task.dart';
import '../../providers/app_providers.dart';

class ActiveDownloadsSection extends ConsumerWidget {
  const ActiveDownloadsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(downloadTasksProvider);
    final manager = ref.watch(downloadManagerProvider);
    final tasks = tasksAsync.maybeWhen(
      data: (value) => value,
      orElse: () => manager.tasks,
    );
    final activeTasks = tasks
        .where(
          (task) =>
              task.status == DownloadTaskStatus.pending ||
              task.status == DownloadTaskStatus.downloading,
        )
        .toList();

    if (activeTasks.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '下载中',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < activeTasks.length; i++) ...[
          _TaskCard(
            task: activeTasks[i],
            onCancel: () => manager.cancelTask(activeTasks[i].id),
          ),
          if (i != activeTasks.length - 1) const SizedBox(height: 12),
        ],
        const SizedBox(height: 20),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onCancel,
  });

  final DownloadTask task;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final statusText = task.status == DownloadTaskStatus.pending ? '等待中' : '下载中';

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
                Icon(
                  Icons.circle,
                  size: 10,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(statusText),
                if (task.status == DownloadTaskStatus.downloading &&
                    task.etaSeconds > 0) ...[
                  const SizedBox(width: 12),
                  Text('剩余 ${task.etaSeconds}s'),
                ],
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: task.progress / 100),
            const SizedBox(height: 4),
            Text('${task.progress.toStringAsFixed(1)}%'),
            if (task.error != null) ...[
              const SizedBox(height: 8),
              Text(
                task.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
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
        ),
      ),
    );
  }
}
