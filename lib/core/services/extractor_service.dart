import 'package:extractor/extractor.dart';

import '../utils/yt_dlp_options.dart';

class ExtractorService {
  ExtractorService._();

  static final ExtractorService instance = ExtractorService._();

  final YoutubeDLFlutter _client = YoutubeDLFlutter.instance;
  bool _initialized = false;

  YoutubeDLFlutter get client => _client;
  bool get isInitialized => _initialized;

  Future<InitResult> initialize() async {
    if (_initialized) {
      return InitResult(success: true);
    }

    final result = await _client.initialize(
      enableFFmpeg: true,
      enableAria2c: true,
    );
    _initialized = result.success;
    return result;
  }

  Future<VideoInfo> getVideoInfo(String url) {
    return _client.getVideoInfo(url);
  }

  Future<VideoInfo> getVideoInfoWithOptions(
    String url,
    Map<String, String> options,
  ) {
    return _client.getVideoInfoWithOptions(url, options);
  }

  Future<VideoInfo> getVideoInfoForUrl(
    String url, {
    String? cookiesPath,
  }) async {
    final options = YtDlpOptions.forInfo(url: url, cookiesPath: cookiesPath);
    if (options.isEmpty) {
      return getVideoInfo(url);
    }
    return getVideoInfoWithOptions(url, options);
  }

  Future<DownloadResult> download(DownloadRequest request) {
    return _client.download(request);
  }

  Future<bool> cancelDownload(String processId) {
    return _client.cancelDownload(processId);
  }

  Future<VersionInfo> getVersion() {
    return _client.getVersion();
  }

  Future<UpdateResult> updateYoutubeDl({
    UpdateChannel channel = UpdateChannel.stable,
  }) async {
    final init = await initialize();
    if (!init.success) {
      return UpdateResult(
        status: OperationStatus.error,
        errorMessage: init.errorMessage ?? '下载引擎初始化失败',
      );
    }

    return _client.updateYoutubeDL(channel: channel);
  }
}
