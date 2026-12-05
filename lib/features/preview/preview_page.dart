import 'package:extractor/extractor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/format_option.dart';
import '../../core/services/cookie_service.dart';
import '../../core/services/extractor_service.dart';
import '../../core/utils/error_message_helper.dart';
import '../../core/utils/platform_download_config.dart';
import '../../core/utils/url_parser.dart';
import '../../core/utils/yt_dlp_options.dart';
import '../../providers/app_providers.dart';

class PreviewPage extends ConsumerStatefulWidget {
  const PreviewPage({super.key, required this.url});

  final String url;

  @override
  ConsumerState<PreviewPage> createState() => _PreviewPageState();
}

class _PreviewPageState extends ConsumerState<PreviewPage> {
  VideoInfo? _info;
  String? _error;
  bool _loading = true;
  int _selectedFormatIndex = 0;

  final _formats = FormatOption.presets();

  String get _pageUrl => UrlParser.normalizeUrl(widget.url);

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final init = await ExtractorService.instance.initialize();
      if (!init.success) {
        throw Exception(init.errorMessage ?? '下载引擎初始化失败');
      }

      final cookiesPath = await CookieService.instance.getCookiesPath();
      final info = await ExtractorService.instance.getVideoInfoForUrl(
        _pageUrl,
        cookiesPath: cookiesPath,
      );
      if (!mounted) {
        return;
      }

      final settings = ref.read(appSettingsProvider);
      final defaultIndex = _formats.indexWhere(
        (f) => f.template == settings.defaultTemplate,
      );

      setState(() {
        _info = info;
        _loading = false;
        if (defaultIndex >= 0) {
          _selectedFormatIndex = defaultIndex;
        }
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _startDownload() async {
    final info = _info;
    if (info == null) {
      return;
    }

    final storage = ref.read(storageServiceProvider);
    final settings = ref.read(appSettingsProvider);
    final outputPath = await storage.resolveDownloadDirectory(
      overridePath: settings.downloadDirectory,
    );

    final format = _formats[_selectedFormatIndex];
    final manager = ref.read(downloadManagerProvider);

    await manager.enqueue(
      url: _pageUrl,
      title: info.title ?? '未命名视频',
      format: format,
      outputPath: outputPath,
    );

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已开始下载')),
    );
    context.go('/download');
  }

  String _formatDuration(int? seconds) {
    if (seconds == null || seconds <= 0) {
      return '未知';
    }
    final duration = Duration(seconds: seconds);
    return DateFormat('HH:mm:ss').format(
      DateTime(0).add(duration),
    );
  }

  void _leavePreview() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _leavePreview();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('视频预览'),
          leading: BackButton(onPressed: _leavePreview),
        ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(),
      bottomNavigationBar: _info == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _startDownload,
                  icon: const Icon(Icons.download),
                  label: const Text('开始下载'),
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildError() {
    final rawError = _error!;
    final pageUrl = _pageUrl;
    final isYoutube = UrlParser.isYoutubeUrl(pageUrl);
    final isX = UrlParser.isTwitterUrl(pageUrl);
    final videoPlatform = PlatformDownloadConfig.detect(pageUrl);
    final showYoutubeHint = isYoutube &&
        YtDlpOptions.isCookieRelatedError(rawError);
    final showXHint =
        isX && YtDlpOptions.isXAuthRelatedError(rawError);
    final showPlatformHint = videoPlatform != null &&
        PlatformDownloadConfig.isAuthRelatedError(pageUrl, rawError);
    final showCookieHint =
        showYoutubeHint || showXHint || showPlatformHint;
    final userMessage =
        ErrorMessageHelper.userMessage(rawError, url: widget.url);

    String title = '无法解析视频';
    if (showYoutubeHint) {
      title = '需要登录 YouTube';
    } else if (showXHint) {
      title = '需要登录 X 或权限不足';
    } else if (showPlatformHint && videoPlatform != null) {
      title = PlatformDownloadConfig.authHintTitle(videoPlatform);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(
            showCookieHint ? Icons.login : Icons.error_outline,
            size: 64,
            color: Colors.orange,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            userMessage,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (showYoutubeHint) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () async {
                final saved = await context.push<bool>('/youtube-login');
                if (saved == true && mounted) {
                  _loadInfo();
                }
              },
              icon: const Icon(Icons.login),
              label: const Text('应用内登录 YouTube'),
            ),
            const SizedBox(height: 8),
            Text(
              '登录完成后点击右上角「保存 Cookies」，返回此页点重试',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ],
          if (showXHint) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () async {
                final saved = await context.push<bool>('/x-login');
                if (saved == true && mounted) {
                  _loadInfo();
                }
              },
              icon: const Icon(Icons.login),
              label: const Text('应用内登录 X'),
            ),
            const SizedBox(height: 8),
            Text(
              '登录后保存 Cookies，再返回此页重试。受限内容需使用能看到该帖的账号。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ],
          if (isX && !showXHint) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final saved = await context.push<bool>('/x-login');
                if (saved == true && mounted) {
                  _loadInfo();
                }
              },
              icon: const Icon(Icons.login),
              label: const Text('仍失败？尝试登录 X'),
            ),
          ],
          if (showPlatformHint) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () async {
                final route =
                    PlatformDownloadConfig.loginRoute(videoPlatform);
                final saved = await context.push<bool>(route);
                if (saved == true && mounted) {
                  _loadInfo();
                }
              },
              icon: const Icon(Icons.login),
              label: Text(PlatformDownloadConfig.loginLabel(videoPlatform)),
            ),
            const SizedBox(height: 8),
            Text(
              '登录后保存 Cookies，返回此页点重试。请保持 yt-dlp 为较新版本。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ],
          if (videoPlatform != null && !showPlatformHint) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                final route =
                    PlatformDownloadConfig.loginRoute(videoPlatform);
                final saved = await context.push<bool>(route);
                if (saved == true && mounted) {
                  _loadInfo();
                }
              },
              icon: const Icon(Icons.login),
              label: Text(
                '仍失败？${PlatformDownloadConfig.loginLabel(videoPlatform)}',
              ),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: _loadInfo,
            child: const Text('重试'),
          ),
          if (rawError.length > userMessage.length) ...[
            const SizedBox(height: 16),
            ExpansionTile(
              title: const Text('查看详细错误'),
              children: [
                SelectableText(
                  rawError,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final info = _info!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (info.thumbnail != null && info.thumbnail!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                info.thumbnail!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.video_library, size: 48),
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          info.title ?? '未命名视频',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text('上传者: ${info.uploader ?? '未知'}'),
        Text('时长: ${_formatDuration(info.duration)}'),
        if (info.viewCount != null)
          Text('播放量: ${NumberFormat.decimalPattern().format(info.viewCount)}'),
        const SizedBox(height: 24),
        Text(
          '选择画质 / 格式',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...List.generate(_formats.length, (index) {
          final format = _formats[index];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: RadioListTile<int>(
              value: index,
              groupValue: _selectedFormatIndex,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedFormatIndex = value);
                }
              },
              title: Text(format.label),
              subtitle: Text(format.description),
            ),
          );
        }),
        const SizedBox(height: 80),
      ],
    );
  }
}
