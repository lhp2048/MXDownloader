import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/url_parser.dart';
import '../../providers/app_providers.dart';
import '../download/download_page.dart';
import 'supported_platforms_dialog.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openPreview() {
    final url = UrlParser.extractUrl(_controller.text);
    if (url == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效的视频链接')),
      );
      return;
    }
    context.push('/preview?url=${Uri.encodeComponent(url)}');
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('剪贴板为空')),
        );
      }
      return;
    }

    final url = UrlParser.extractUrl(text) ?? text;
    setState(() {
      _controller.text = url;
      _controller.selection = TextSelection.collapsed(offset: url.length);
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            UrlParser.extractUrl(text) != null ? '已粘贴链接' : '已粘贴文本',
          ),
        ),
      );
    }
  }

  Widget _buildEngineStatus(bool? ready) {
    final isReady = ready == true;
    final label = ready == null
        ? '引擎初始化中...'
        : isReady
            ? '下载引擎已就绪'
            : '下载引擎未就绪';
    final icon = ready == null
        ? Icons.hourglass_top
        : isReady
            ? Icons.check_circle
            : Icons.error_outline;
    final color = ready == null
        ? Theme.of(context).colorScheme.outline
        : isReady
            ? Colors.green
            : Colors.orange;

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: ready == true ? () => showSupportedPlatformsDialog(context) : null,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isReady) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.info_outline,
                  size: 14,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final init = ref.watch(extractorInitProvider);
    final history = ref.watch(downloadHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('MXDownloader'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: init.when(
                data: (ready) => _buildEngineStatus(ready),
                loading: () => _buildEngineStatus(null),
                error: (e, _) => _buildEngineStatus(false),
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const ActiveDownloadsSection(),
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              labelText: '粘贴视频链接',
              hintText: 'https://www.youtube.com/watch?v=...',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () => _controller.clear(),
              ),
            ),
            keyboardType: TextInputType.url,
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(Icons.content_paste),
                  label: const Text('粘贴'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _openPreview,
                  icon: const Icon(Icons.search),
                  label: const Text('解析视频'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => showSupportedPlatformsDialog(context),
              icon: const Icon(Icons.public, size: 18),
              label: const Text('查看支持的平台'),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '最近下载',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          history.when(
            data: (items) {
              if (items.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('暂无下载记录'),
                  ),
                );
              }

              final recent = items.take(5).toList();
              return Column(
                children: recent
                    .map(
                      (item) => Card(
                        child: ListTile(
                          leading: const Icon(Icons.video_file),
                          title: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(item.formatLabel),
                          onTap: () => context.go('/history'),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('加载历史失败: $e'),
          ),
        ],
      ),
    );
  }
}
