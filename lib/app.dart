import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/auth/app_lock_gate.dart';
import 'features/download/download_page.dart';
import 'features/history/history_page.dart';
import 'features/home/home_page.dart';
import 'features/player/media_player_args.dart';
import 'features/player/media_player_page.dart';
import 'features/preview/preview_page.dart';
import 'features/settings/settings_page.dart';
import 'features/settings/youtube_login_page.dart';
import 'features/settings/platform_login_page.dart';
import 'features/settings/x_login_page.dart';
import 'core/services/platform_cookie_config.dart';
import 'features/share/share_listener.dart';
import 'features/shell/download_notice_listener.dart';
import 'features/shell/app_shell.dart';
import 'providers/app_providers.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    routes: [
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomePage(),
            ),
          ),
          GoRoute(
            path: '/download',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DownloadPage(),
            ),
          ),
          GoRoute(
            path: '/history',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HistoryPage(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsPage(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/preview',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final url = state.uri.queryParameters['url'] ?? '';
          return PreviewPage(url: url);
        },
      ),
      GoRoute(
        path: '/youtube-login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const YoutubeLoginPage(),
      ),
      GoRoute(
        path: '/x-login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const XLoginPage(),
      ),
      GoRoute(
        path: '/platform-login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final platform =
              PlatformCookieConfig.fromQueryParam(state.uri.queryParameters['platform']);
          if (platform == null) {
            return const Scaffold(
              body: Center(child: Text('未知平台')),
            );
          }
          return PlatformLoginPage(platform: platform);
        },
      ),
      GoRoute(
        path: '/player',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is MediaPlayerArgs) {
            return MediaPlayerPage(args: extra);
          }
          return MediaPlayerPage(
            args: MediaPlayerArgs(
              filePath: state.uri.queryParameters['path'] ?? '',
              title: state.uri.queryParameters['title'],
            ),
          );
        },
      ),
    ],
  );
});

class MXDownloaderApp extends ConsumerWidget {
  const MXDownloaderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(extractorInitProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'MXDownloader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      locale: const Locale('zh', 'CN'),
      routerConfig: router,
      builder: (context, child) {
        return AppLockGate(
          child: DownloadNoticeListener(
            child: ShareListener(child: child ?? const SizedBox.shrink()),
          ),
        );
      },
    );
  }
}
