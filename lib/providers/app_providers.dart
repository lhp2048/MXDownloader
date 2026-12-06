import 'package:extractor/extractor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/app_settings.dart';
import '../core/models/download_history_item.dart';
import '../core/models/download_task.dart';
import '../core/services/download_manager.dart';
import '../core/services/extractor_service.dart';
import '../core/services/storage_service.dart';
import '../core/models/cookie_platform.dart';
import '../core/services/cookie_service.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  throw UnimplementedError('StorageService must be overridden');
});

final extractorServiceProvider = Provider<ExtractorService>((ref) {
  return ExtractorService.instance;
});

final downloadManagerProvider = Provider<DownloadManager>((ref) {
  final extractor = ref.watch(extractorServiceProvider);
  final storage = ref.watch(storageServiceProvider);
  final manager = DownloadManager(extractor, storage);
  manager.onHistoryAdded = () => ref.invalidate(downloadHistoryProvider);
  manager.onDownloadMessage = (message) {
    ref.read(downloadNoticeProvider.notifier).state = message;
  };
  manager.initializeListeners();
  ref.onDispose(manager.dispose);
  return manager;
});

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) {
  final storage = ref.watch(storageServiceProvider);
  return AppSettingsNotifier(storage);
});

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier(this._storage) : super(_storage.loadSettings());

  final StorageService _storage;

  Future<void> update(AppSettings settings) async {
    state = settings;
    await _storage.saveSettings(settings);
  }

  Future<void> setDefaultTemplate(DownloadTemplate template) async {
    await update(state.copyWith(defaultTemplate: template));
  }

  Future<void> setDownloadDirectory(String? path) async {
    await update(state.copyWith(downloadDirectory: path));
  }

  Future<void> setAutoSaveToGallery(bool enabled) async {
    await update(state.copyWith(autoSaveToGallery: enabled));
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    await update(state.copyWith(biometricLockEnabled: enabled));
  }

  Future<void> setAllowDeviceCredential(bool enabled) async {
    await update(state.copyWith(allowDeviceCredential: enabled));
  }

  Future<void> refreshVersions() async {
    final version = await ExtractorService.instance.getVersion();
    await update(
      state.copyWith(
        ytdlpVersion: version.youtubeDlVersion,
        ffmpegVersion: version.ffmpegVersion,
      ),
    );
  }
}

final downloadTasksProvider = StreamProvider<List<DownloadTask>>((ref) {
  final manager = ref.watch(downloadManagerProvider);
  return manager.tasksStream;
});

final downloadHistoryProvider =
    FutureProvider<List<DownloadHistoryItem>>((ref) async {
  final storage = ref.watch(storageServiceProvider);
  return storage.loadHistory();
});

final extractorInitProvider = FutureProvider<bool>((ref) async {
  final result = await ExtractorService.instance.initialize();
  if (result.success) {
    ref.read(appSettingsProvider.notifier).refreshVersions();
  }
  return result.success;
});

final cookiesReadyProvider = FutureProvider<bool>((ref) async {
  return CookieService.instance.hasCookies();
});

final youtubeCookiesReadyProvider = FutureProvider<bool>((ref) async {
  return CookieService.instance.hasYoutubeCookies();
});

final xCookiesReadyProvider = FutureProvider<bool>((ref) async {
  return CookieService.instance.hasXCookies();
});

final platformCookiesReadyProvider =
    FutureProvider.family<bool, CookiePlatform>((ref, platform) async {
  return CookieService.instance.hasPlatformCookies(platform);
});

final downloadNoticeProvider = StateProvider<String?>((ref) => null);

/// 只在当前进程有效。完全退出 App 后恢复启动验证。
final biometricLockPausedProvider = StateProvider<bool>((ref) => false);
