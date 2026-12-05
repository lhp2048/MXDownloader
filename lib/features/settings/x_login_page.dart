import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/cookie_service.dart';
import '../../providers/app_providers.dart';

class XLoginPage extends ConsumerStatefulWidget {
  const XLoginPage({super.key});

  @override
  ConsumerState<XLoginPage> createState() => _XLoginPageState();
}

class _XLoginPageState extends ConsumerState<XLoginPage> {
  double _progress = 0;
  bool _saving = false;

  static const _chromeMobileUa =
      'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  Future<void> _saveCookies() async {
    setState(() => _saving = true);

    try {
      final result = await CookieService.instance.saveXFromWebView();
      if (!mounted) {
        return;
      }

      if (result.success) {
        ref.invalidate(cookiesReadyProvider);
        ref.invalidate(xCookiesReadyProvider);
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
        title: const Text('登录 X'),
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
              '在下方登录 X 账号。登录成功后点右上角「保存 Cookies」。'
              '受限或年龄限制的视频通常需要登录后才能解析。',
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
                url: WebUri('https://x.com/i/flow/login'),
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