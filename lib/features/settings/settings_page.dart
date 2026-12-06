import 'package:extractor/extractor.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/cookie_platform.dart';
import '../../core/services/cookie_service.dart';
import '../../core/services/platform_cookie_config.dart';
import '../../core/services/youtube_cookie_import.dart';
import '../../core/widgets/reveal_expand.dart';
import '../../core/services/extractor_service.dart';
import '../../core/utils/ytdlp_update_helper.dart';
import '../../providers/app_providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _updating = false;
  String? _updateMessage;
  bool _qualitySectionOpen = false;
  bool _loginSectionOpen = false;
  bool _engineSectionOpen = false;
  CookiePlatform? _expandedPlatform;

  static const _loginPlatforms = CookiePlatform.values;

  Future<void> _updateYtdlp() async {
    setState(() {
      _updating = true;
      _updateMessage = null;
    });

    try {
      final result = await ExtractorService.instance.updateYoutubeDl();
      if (!mounted) {
        return;
      }

      setState(() {
        _updateMessage = YtDlpUpdateHelper.formatResult(result);
      });

      if (result.status == OperationStatus.success) {
        await ref.read(appSettingsProvider.notifier).refreshVersions();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _updateMessage = YtDlpUpdateHelper.userUpdateError('$e'));
      }
    } finally {
      if (mounted) {
        setState(() => _updating = false);
      }
    }
  }

  Future<void> _pickDownloadDirectory() async {
    final path = await FilePicker.platform.getDirectoryPath();
    if (path == null || path.isEmpty) {
      return;
    }
    await _applyDownloadDirectory(path);
  }

  Future<void> _applyDownloadDirectory(String path) async {
    try {
      final storage = ref.read(storageServiceProvider);
      final resolved = await storage.resolveDownloadDirectory(
        overridePath: path,
      );
      await ref
          .read(appSettingsProvider.notifier)
          .setDownloadDirectory(resolved);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('下载目录: $resolved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('目录无效: $e')),
        );
      }
    }
  }

  Future<void> _resetDownloadDirectory() async {
    await ref.read(appSettingsProvider.notifier).setDownloadDirectory(null);
    final storage = ref.read(storageServiceProvider);
    final path = await storage.resolveDownloadDirectory();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已恢复默认: $path')),
      );
    }
  }

  String _displayDownloadDirectory(String? path) {
    if (path == null || path.isEmpty) {
      return '默认（${AppConstants.privateDownloadHint}）';
    }
    return path;
  }

  Widget _qualitySection(AppSettings settings) {
    return Column(
      children: [
        ListTile(
          title: const Text('默认画质'),
          subtitle: Text(_templateLabel(settings.defaultTemplate)),
          trailing: Icon(
            _qualitySectionOpen ? Icons.expand_less : Icons.expand_more,
          ),
          onTap: () =>
              setState(() => _qualitySectionOpen = !_qualitySectionOpen),
        ),
        RevealExpand(
          visible: _qualitySectionOpen,
          child: Column(
            children: [
              for (final template in DownloadTemplate.values)
                if (template != DownloadTemplate.videoOnly)
                  RadioListTile<DownloadTemplate>(
                    value: template,
                    groupValue: settings.defaultTemplate,
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(appSettingsProvider.notifier)
                            .setDefaultTemplate(value);
                      }
                    },
                    title: Text(_templateLabel(template)),
                    subtitle: Text(DownloadTemplates.getDescription(template)),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _platformLoginSection() {
    return Column(
      children: [
        ListTile(
          title: const Text('平台登录'),
          subtitle: const Text('需要账号的视频，展开后登录对应平台'),
          trailing: Icon(
            _loginSectionOpen ? Icons.expand_less : Icons.expand_more,
          ),
          onTap: () {
            setState(() {
              _loginSectionOpen = !_loginSectionOpen;
              if (!_loginSectionOpen) {
                _expandedPlatform = null;
              }
            });
          },
        ),
        RevealExpand(
          visible: _loginSectionOpen,
          child: Column(
            children: [
              for (final platform in _loginPlatforms)
                _platformLoginTile(platform),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextButton(
                  onPressed: _clearAllCookies,
                  child: const Text('清除全部登录状态'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _platformLoginTile(CookiePlatform platform) {
    final config = PlatformCookieConfig.forPlatform(platform);
    final readyAsync = ref.watch(platformCookiesReadyProvider(platform));
    final expanded = _expandedPlatform == platform;
    final loggedIn = readyAsync.maybeWhen(
      data: (ready) => ready,
      orElse: () => false,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: Column(
        children: [
          ListTile(
            title: Text(config.title),
            subtitle: readyAsync.when(
              data: (ready) => Text(ready ? '已登录' : '未登录'),
              loading: () => const Text('检查中...'),
              error: (_, __) => const Text('未登录'),
            ),
            trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
            onTap: () {
              setState(() {
                _expandedPlatform = expanded ? null : platform;
              });
            },
          ),
          RevealExpand(
            visible: expanded,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => context.push(
                            PlatformCookieConfig.loginRoute(platform),
                          ),
                          child: Text(
                            loggedIn ? '重新登录' : config.actionLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: loggedIn
                              ? () => _clearPlatform(platform, config.title)
                              : null,
                          child: const Text('清除'),
                        ),
                      ),
                    ],
                  ),
                  if (platform == CookiePlatform.youtube) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _importYoutubeCookies,
                      icon: const Icon(Icons.file_open),
                      label: const Text('导入 cookies.txt'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _engineSection(AppSettings settings) {
    return Column(
      children: [
        ListTile(
          title: const Text('yt-dlp / FFmpeg'),
          subtitle: const Text('查看版本，并检查更新 yt-dlp'),
          trailing: Icon(
            _engineSectionOpen ? Icons.expand_less : Icons.expand_more,
          ),
          onTap: () => setState(() => _engineSectionOpen = !_engineSectionOpen),
        ),
        RevealExpand(
          visible: _engineSectionOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                title: const Text('yt-dlp 版本'),
                subtitle: Text(settings.ytdlpVersion ?? '未知'),
              ),
              ListTile(
                title: const Text('FFmpeg 版本'),
                subtitle: Text(settings.ffmpegVersion ?? '未知'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FilledButton.icon(
                  onPressed: _updating ? null : _updateYtdlp,
                  icon: _updating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.system_update),
                  label: Text(_updating ? '更新中...' : '检查并更新 yt-dlp'),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  '更新需访问 GitHub。网络受限时可能失败，内置版本仍可下载。',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
              if (_updateMessage != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(_updateMessage!),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _importYoutubeCookies() async {
    final result = await YoutubeCookieImport.pick();
    if (!mounted || result == null) {
      return;
    }
    if (result.success) {
      ref.invalidate(cookiesReadyProvider);
      ref.invalidate(platformCookiesReadyProvider(CookiePlatform.youtube));
      ref.invalidate(youtubeCookiesReadyProvider);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  Future<void> _clearPlatform(CookiePlatform platform, String title) async {
    await CookieService.instance.clearPlatformCookies(platform);
    ref.invalidate(cookiesReadyProvider);
    ref.invalidate(platformCookiesReadyProvider(platform));
    ref.invalidate(youtubeCookiesReadyProvider);
    ref.invalidate(xCookiesReadyProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已清除 $title Cookies')),
      );
    }
  }

  Future<void> _clearAllCookies() async {
    await CookieService.instance.clearCookies();
    ref.invalidate(cookiesReadyProvider);
    ref.invalidate(youtubeCookiesReadyProvider);
    ref.invalidate(xCookiesReadyProvider);
    for (final platform in _loginPlatforms) {
      ref.invalidate(platformCookiesReadyProvider(platform));
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已清除全部 Cookies')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(extractorInitProvider);
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
      ),
      body: ListView(
        children: [
          _qualitySection(settings),
          const Divider(),
          ListTile(
            title: const Text('下载目录'),
            subtitle: Text(_displayDownloadDirectory(settings.downloadDirectory)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDownloadDirectory,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('选择文件夹'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _resetDownloadDirectory,
                  child: const Text('恢复默认目录'),
                ),
              ],
            ),
          ),
          const Divider(),
          const ListTile(
            title: Text('安全'),
            subtitle: Text('应用启动与从后台返回时的身份验证'),
          ),
          SwitchListTile(
            title: const Text('启动时验证身份'),
            subtitle: const Text('打开 App 或从后台返回时需验证'),
            value: settings.biometricLockEnabled,
            onChanged: (value) {
              ref
                  .read(appSettingsProvider.notifier)
                  .setBiometricLockEnabled(value);
            },
          ),
          SwitchListTile(
            title: const Text('允许设备密码'),
            subtitle: const Text('除指纹/面容外，可使用锁屏 PIN 或图案'),
            value: settings.allowDeviceCredential,
            onChanged: settings.biometricLockEnabled
                ? (value) {
                    ref
                        .read(appSettingsProvider.notifier)
                        .setAllowDeviceCredential(value);
                  }
                : null,
          ),
          SwitchListTile(
            title: const Text('临时关闭验证'),
            subtitle: const Text('本次运行期间，打开或回到 App 不再验证。完全退出后恢复'),
            value: ref.watch(biometricLockPausedProvider),
            onChanged: settings.biometricLockEnabled
                ? (value) {
                    ref.read(biometricLockPausedProvider.notifier).state = value;
                  }
                : null,
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('保存到系统相册'),
            subtitle: const Text(
              '开启后会在相册额外复制一份（约占用双倍空间），仅视频',
            ),
            value: settings.autoSaveToGallery,
            onChanged: (value) {
              ref.read(appSettingsProvider.notifier).setAutoSaveToGallery(value);
            },
          ),
          const Divider(),
          _platformLoginSection(),
          const Divider(),
          _engineSection(settings),
          const Divider(),
          const ListTile(
            title: Text('关于'),
            subtitle: Text(
              'MXDownloader 使用 extractor / yt-dlp 下载视频。\n'
              '依赖 youtubedl-android (GPL-3.0)。\n'
              '仅供个人学习使用，请遵守各平台服务条款。',
            ),
          ),
        ],
      ),
    );
  }

  String _templateLabel(DownloadTemplate template) {
    return switch (template) {
      DownloadTemplate.bestQuality => '最佳画质',
      DownloadTemplate.audioOnly => '仅音频',
      DownloadTemplate.videoOnly => '仅视频',
      DownloadTemplate.video1080p => '1080p',
      DownloadTemplate.video720p => '720p',
      DownloadTemplate.video480p => '480p',
      DownloadTemplate.smallSize => '小体积',
    };
  }
}
