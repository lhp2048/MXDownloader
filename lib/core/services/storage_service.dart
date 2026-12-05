import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/download_history_item.dart';
import '../utils/storage_permission_helper.dart';

class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;
  List<DownloadHistoryItem>? _historyCache;

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(AppConstants.settingsKey);
    if (raw == null || raw.isEmpty) {
      return AppSettings();
    }
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(
      AppConstants.settingsKey,
      jsonEncode(settings.toJson()),
    );
  }

  Future<String> resolveDownloadDirectory({String? overridePath}) async {
    if (overridePath != null && overridePath.isNotEmpty) {
      if (_isAppPrivatePath(overridePath)) {
        return _ensureDirectory(overridePath);
      }
      await StoragePermissionHelper.ensureDownloadAccess();
      return _ensureDirectory(overridePath);
    }

    return _defaultPrivateDownloadDirectory();
  }

  Future<String> _defaultPrivateDownloadDirectory() async {
    final external = await getExternalStorageDirectory();
    if (external != null) {
      return _ensureDirectory(
        '${external.path}/${AppConstants.defaultDownloadFolder}',
      );
    }

    final documents = await getApplicationDocumentsDirectory();
    return _ensureDirectory(
      '${documents.path}/${AppConstants.defaultDownloadFolder}',
    );
  }

  Future<String> _ensureDirectory(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  bool _isAppPrivatePath(String path) {
    final normalized = path.replaceAll('\\', '/');
    return normalized.contains('/Android/data/') ||
        normalized.contains('/Android/obb/');
  }

  Future<List<DownloadHistoryItem>> loadHistory() async {
    if (_historyCache != null) {
      return List<DownloadHistoryItem>.from(_historyCache!);
    }

    final file = await _historyFile();
    if (!await file.exists()) {
      _historyCache = [];
      return [];
    }

    final content = await file.readAsString();
    if (content.trim().isEmpty) {
      _historyCache = [];
      return [];
    }

    final list = (jsonDecode(content) as List<dynamic>)
        .map((e) => DownloadHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
    _historyCache = list;
    return List<DownloadHistoryItem>.from(list);
  }

  Future<void> addHistoryItem(DownloadHistoryItem item) async {
    final history = await loadHistory();
    history.insert(0, item);
    _historyCache = history;
    await _writeHistory(history);
  }

  Future<void> removeHistoryItem(String id) async {
    final history = await loadHistory();
    history.removeWhere((item) => item.id == id);
    _historyCache = history;
    await _writeHistory(history);
  }

  Future<File> _historyFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/${AppConstants.historyFileName}');
  }

  Future<void> _writeHistory(List<DownloadHistoryItem> history) async {
    final file = await _historyFile();
    final encoded = jsonEncode(history.map((e) => e.toJson()).toList());
    await file.writeAsString(encoded);
  }
}
