import 'dart:async';
import 'dart:io';

import 'package:extractor/extractor.dart';
import 'package:uuid/uuid.dart';

import '../models/download_history_item.dart';
import '../models/download_task.dart';
import '../models/format_option.dart';
import '../utils/download_file_resolver.dart';
import 'cookie_service.dart';
import 'extractor_service.dart';
import 'gallery_service.dart';
import 'storage_service.dart';

class DownloadManager {
  DownloadManager(this._extractor, this._storage);

  final ExtractorService _extractor;
  final StorageService _storage;
  final _uuid = const Uuid();

  final List<DownloadTask> _tasks = [];
  final _controller = StreamController<List<DownloadTask>>.broadcast();

  /// 下载完成并写入历史后回调（用于刷新历史页等）
  void Function()? onHistoryAdded;

  /// 下载完成后的提示（如同步到相册结果）
  void Function(String message)? onDownloadMessage;

  StreamSubscription<DownloadProgress>? _progressSub;
  StreamSubscription<DownloadState>? _stateSub;
  StreamSubscription<DownloadError>? _errorSub;

  Stream<List<DownloadTask>> get tasksStream {
    return Stream<List<DownloadTask>>.multi((controller) {
      controller.add(List.unmodifiable(_tasks));
      final subscription = _controller.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = subscription.cancel;
    });
  }
  List<DownloadTask> get tasks => List.unmodifiable(_tasks);

  void initializeListeners() {
    _progressSub?.cancel();
    _stateSub?.cancel();
    _errorSub?.cancel();

    _progressSub = _extractor.client.onProgress.listen(_onProgress);
    _stateSub = _extractor.client.onStateChanged.listen(_onStateChanged);
    _errorSub = _extractor.client.onError.listen(_onError);
  }

  void dispose() {
    _progressSub?.cancel();
    _stateSub?.cancel();
    _errorSub?.cancel();
    _controller.close();
  }

  DownloadTask? taskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) {
        return task;
      }
    }
    return null;
  }

  Future<DownloadTask> enqueue({
    required String url,
    required String title,
    required FormatOption format,
    required String outputPath,
  }) async {
    final task = DownloadTask(
      id: _uuid.v4(),
      url: url,
      title: title,
      formatLabel: format.label,
      status: DownloadTaskStatus.pending,
    );
    _tasks.insert(0, task);
    _emit();

    unawaited(_runDownload(task, format, outputPath));
    return task;
  }

  Future<void> cancelTask(String taskId) async {
    final task = taskById(taskId);
    if (task == null) {
      return;
    }

    await _extractor.cancelDownload(taskId);
    task.status = DownloadTaskStatus.cancelled;
    _removeTask(taskId);
  }

  Future<void> _runDownload(
    DownloadTask task,
    FormatOption format,
    String outputPath,
  ) async {
    task.status = DownloadTaskStatus.downloading;
    _emit();

    try {
      final cookiesPath = await CookieService.instance.getCookiesPath();
      final request = format.toRequest(
        url: task.url,
        outputPath: outputPath,
        processId: task.id,
        cookiesPath: cookiesPath,
      );

      final result = await _extractor.download(request);
      if (task.status == DownloadTaskStatus.cancelled) {
        return;
      }

      if (result.status == OperationStatus.success) {
        task.status = DownloadTaskStatus.completed;
        task.progress = 100;

        final resolvedPath = await DownloadFileResolver.resolve(
          outputDirectory: outputPath,
          title: task.title,
          reportedPath: result.outputPath,
        );

        if (resolvedPath == null) {
          task.status = DownloadTaskStatus.failed;
          task.error = '下载完成但未找到视频文件，请检查 Download/MXDownloader 目录';
          _emit();
          return;
        }

        task.outputPath = resolvedPath;

        final file = File(resolvedPath);
        final size = await file.length();
        if (size <= 0) {
          task.status = DownloadTaskStatus.failed;
          task.error = '下载文件为空或已损坏';
          _emit();
          return;
        }

        await _storage.addHistoryItem(
          DownloadHistoryItem(
            id: task.id,
            title: task.title,
            filePath: resolvedPath,
            sourceUrl: task.url,
            downloadedAt: DateTime.now(),
            fileSizeBytes: size,
            formatLabel: task.formatLabel,
          ),
        );

        final settings = _storage.loadSettings();
        if (settings.autoSaveToGallery) {
          final galleryResult =
              await GalleryService.instance.saveMedia(resolvedPath);
          if (galleryResult.success) {
            onDownloadMessage?.call(galleryResult.message);
          }
        }

        onHistoryAdded?.call();
        _removeTask(task.id);
        return;
      } else if (result.status == OperationStatus.cancelled) {
        task.status = DownloadTaskStatus.cancelled;
        _removeTask(task.id);
        return;
      } else {
        task.status = DownloadTaskStatus.failed;
        task.error = result.errorMessage ?? '下载失败';
      }
    } catch (e) {
      if (task.status != DownloadTaskStatus.cancelled) {
        task.status = DownloadTaskStatus.failed;
        task.error = e.toString();
      }
    }

    _emit();
  }

  void _removeTask(String id) {
    _tasks.removeWhere((task) => task.id == id);
    _emit();
  }

  void _onProgress(DownloadProgress progress) {
    final task = taskById(progress.processId);
    if (task == null) {
      return;
    }
    task.progress = progress.progress;
    task.etaSeconds = progress.etaInSeconds;
    task.status = DownloadTaskStatus.downloading;
    _emit();
  }

  void _onStateChanged(DownloadState state) {
    final task = taskById(state.processId);
    if (task == null) {
      return;
    }

    switch (state.state) {
      case DownloadStateType.started:
        task.status = DownloadTaskStatus.downloading;
        _emit();
      case DownloadStateType.completed:
        // 完成后的清理与历史写入由 _runDownload 统一处理
        break;
      case DownloadStateType.cancelled:
        task.status = DownloadTaskStatus.cancelled;
        _removeTask(state.processId);
      case DownloadStateType.unknown:
        break;
    }
  }

  void _onError(DownloadError error) {
    final task = taskById(error.processId);
    if (task == null) {
      return;
    }
    task.status = DownloadTaskStatus.failed;
    task.error = error.error;
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List.unmodifiable(_tasks));
    }
  }
}
