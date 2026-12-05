import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/cookie_platform.dart';
import '../../core/services/cookie_service.dart';
import '../../core/services/platform_cookie_config.dart';
import '../../providers/app_providers.dart';

class PlatformLoginPage extends ConsumerStatefulWidget {
  const PlatformLoginPage({super.key, required this.platform});

  final CookiePlatform platform;

  @override
  ConsumerState<PlatformLoginPage> createState() => _PlatformLoginPageState();
}

class _PlatformLoginPageState extends ConsumerState<PlatformLoginPage> {
  double _progress = 0;
  bool _saving = false;

  static const _chromeMobileUa =
      'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  PlatformCookieConfig? get _config =>
      PlatformCookieConfig.forPlatform(widget.platform);

  Future<void> _saveCookies() async {
    setState(() => _saving = true);

    try {
      final result =
          await CookieService.instance.savePlatformFromWebView(widget.platform);
      if (!mounted) {
        return;
      }

      if (result.success) {
        ref.invalidate(cookiesReadyProvider);
        ref.invalidate(
          platformCookiesReadyProvider(widget.platform),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = _config;
    if (config == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('登录')),
        body: const Center(child: Text('不支持的平台')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('登录 ${config.title}'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _saveCookies,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存 Cookies'),
          ),
        ],
      ),
      body: Column(
        children: [
          MaterialBanner(
            content: Text(
              '在下方登录 ${config.title}。登录成功后点右上角「保存 Cookies」。'
              '部分视频需要登录后才能解析与下载。',
            ),
            leading: const Icon(Icons.info_outline),
            actions: [
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
                },
                child: const Text('知道了'),
              ),
            ],
          ),
          if (_progress < 1) LinearProgressIndicator(value: _progress),
          Expanded(
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(config.loginUrl)),
              initialSettings: InAppWebViewSettings(
                userAgent: _chromeMobileUa,
                javaScriptEnabled: true,
                domStorageEnabled: true,
                thirdPartyCookiesEnabled: true,
              ),
              onProgressChanged: (controller, progress) {
                setState(() => _progress = progress / 100);
              },
            ),
          ),
        ],
      ),
    );
  }
}