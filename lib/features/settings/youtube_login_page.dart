import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/cookie_service.dart';
import '../../providers/app_providers.dart';

class YoutubeLoginPage extends ConsumerStatefulWidget {
  const YoutubeLoginPage({super.key});

  @override
  ConsumerState<YoutubeLoginPage> createState() => _YoutubeLoginPageState();
}

class _YoutubeLoginPageState extends ConsumerState<YoutubeLoginPage> {
  double _progress = 0;
  bool _saving = false;

  static const _chromeMobileUa =
      'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  Future<void> _saveCookies() async {
    setState(() => _saving = true);

    try {
      final result = await CookieService.instance.saveYoutubeFromWebView();
      if (!mounted) {
        return;
      }

      if (result.success) {
        ref.invalidate(cookiesReadyProvider);
        ref.invalidate(youtubeCookiesReadyProvider);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('登录 YouTube'),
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
            content: const Text(
              '在下方页面登录 YouTube 账号，登录成功后点击右上角「保存 Cookies」。'
              '若 Google 提示浏览器不安全，请改用设置页的「导入 cookies.txt」。',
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
          if (_progress < 1)
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
          Expanded(
            child: InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri(
                  'https://accounts.google.com/ServiceLogin?'
                  'service=youtube&continue=https://www.youtube.com',
                ),
              ),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                domStorageEnabled: true,
                databaseEnabled: true,
                thirdPartyCookiesEnabled: true,
                userAgent: _chromeMobileUa,
                supportMultipleWindows: true,
                javaScriptCanOpenWindowsAutomatically: true,
                useHybridComposition: true,
              ),
              onWebViewCreated: (_) {},
              onProgressChanged: (controller, progress) {
                setState(() => _progress = progress / 100);
              },
              onCreateWindow: (controller, request) async {
                final url = request.request.url;
                if (url != null) {
                  await controller.loadUrl(urlRequest: URLRequest(url: url));
                }
                return false;
              },
            ),
          ),
        ],
      ),
    );
  }
}
