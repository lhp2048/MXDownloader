import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/cookie_platform.dart';
import '../../core/services/cookie_service.dart';
import '../../core/services/platform_cookie_config.dart';
import '../../core/widgets/reveal_expand.dart';
import '../../providers/app_providers.dart';

class PlatformLoginPage extends ConsumerStatefulWidget {
  const PlatformLoginPage({super.key, required this.platform});

  final CookiePlatform platform;

  @override
  ConsumerState<PlatformLoginPage> createState() => _PlatformLoginPageState();
}

class _PlatformLoginPageState extends ConsumerState<PlatformLoginPage> {
  static const _fitDesktopPageScript = r'''
(function () {
  var visual = window.__mxVisual;
  if (!visual) {
    var physical = window.screen.width || 0;
    var dpr = window.devicePixelRatio || 1;
    var fromScreen = physical / dpr;
    var vv = window.visualViewport;
    var seen = (vv && vv.width) ? vv.width : window.innerWidth;
    if (physical > 800 && fromScreen >= 240 && fromScreen <= 560) {
      visual = fromScreen;
    } else if (seen >= 240 && seen <= 560) {
      visual = seen;
    } else if (physical >= 240 && physical <= 560) {
      visual = physical;
    } else {
      visual = fromScreen || seen || 360;
    }
    window.__mxVisual = visual;
  }
  function layout() {
    var meta = document.querySelector('meta[name="viewport"]');
    if (!meta) {
      meta = document.createElement('meta');
      meta.setAttribute('name', 'viewport');
      (document.head || document.documentElement).appendChild(meta);
    }
    meta.setAttribute(
      'content',
      'width=1280, initial-scale=1, minimum-scale=0.2, maximum-scale=4, user-scalable=yes'
    );
    var root = document.documentElement;
    var body = document.body;
    root.style.zoom = String(visual / 1280);
    root.style.overflow = 'visible';
    root.style.height = 'auto';
    root.style.maxHeight = 'none';
    if (!body) return;
    body.style.overflow = 'visible';
    body.style.height = 'auto';
    body.style.maxHeight = 'none';
  }
  layout();
  setTimeout(layout, 350);
  setTimeout(layout, 1200);
})();
''';

  double _progress = 0;
  bool _saving = false;
  bool _hintVisible = false;
  InAppWebViewController? _webViewController;

  Future<void> _fitDesktopPage() async {
    final controller = _webViewController;
    if (controller == null) {
      return;
    }
    if (!PlatformCookieConfig.forPlatform(widget.platform).desktopLayout) {
      return;
    }
    await controller.evaluateJavascript(source: _fitDesktopPageScript);
  }

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 280), () {
      if (mounted) {
        setState(() => _hintVisible = true);
      }
    });
  }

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
        ref.invalidate(platformCookiesReadyProvider(widget.platform));
        ref.invalidate(youtubeCookiesReadyProvider);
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
    final config = PlatformCookieConfig.forPlatform(widget.platform);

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
          RevealExpand(
            visible: _hintVisible,
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.info_outline, size: 18),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        config.hint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _hintVisible = false),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_progress < 1)
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
          Expanded(
            child: InAppWebView(
              initialUrlRequest: URLRequest(url: WebUri(config.loginUrl)),
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                domStorageEnabled: true,
                databaseEnabled: true,
                thirdPartyCookiesEnabled: true,
                userAgent: config.userAgent,
                useWideViewPort: config.desktopLayout,
                loadWithOverviewMode: false,
                supportZoom: true,
                // 空名单表示不发送 X-Requested-With，避免站点把内嵌浏览器改成推广页。
                requestedWithHeaderOriginAllowList: const <String>{},
                supportMultipleWindows: config.handlePopups,
                javaScriptCanOpenWindowsAutomatically: config.handlePopups,
                useHybridComposition: true,
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onLoadStop: (controller, url) {
                _fitDesktopPage();
              },
              onProgressChanged: (controller, progress) {
                setState(() => _progress = progress / 100);
                if (progress == 100) {
                  _fitDesktopPage();
                }
              },
              onCreateWindow: config.handlePopups
                  ? (controller, request) async {
                      final url = request.request.url;
                      if (url != null) {
                        await controller.loadUrl(
                          urlRequest: URLRequest(url: url),
                        );
                      }
                      return false;
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
