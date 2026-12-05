import 'dart:io';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../models/cookie_platform.dart';
import '../utils/netscape_cookie_writer.dart';
import 'platform_cookie_config.dart';

class CookieService {
  CookieService._();

  static final CookieService instance = CookieService._();

  static const _youtubeCollectUrls = [
    'https://www.youtube.com',
    'https://m.youtube.com',
    'https://accounts.google.com',
    'https://www.google.com',
  ];

  static const _xCollectUrls = [
    'https://x.com',
    'https://twitter.com',
    'https://mobile.twitter.com',
  ];

  Future<File> _cookiesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/${AppConstants.cookiesFileName}');
  }

  Future<String> _readFileContent() async {
    final file = await _cookiesFile();
    if (!await file.exists()) {
      return '';
    }
    return file.readAsString();
  }

  Future<bool> hasCookies() async {
    final content = await _readFileContent();
    for (final platform in CookiePlatform.values) {
      if (NetscapeCookieWriter.fileHasPlatformCookies(content, platform)) {
        return true;
      }
    }
    return false;
  }

  Future<bool> hasYoutubeCookies() async {
    final content = await _readFileContent();
    return NetscapeCookieWriter.fileHasYoutubeCookies(content);
  }

  Future<bool> hasXCookies() async {
    final content = await _readFileContent();
    return NetscapeCookieWriter.fileHasXCookies(content);
  }

  Future<bool> hasPlatformCookies(CookiePlatform platform) async {
    final content = await _readFileContent();
    return NetscapeCookieWriter.fileHasPlatformCookies(content, platform);
  }

  Future<String?> getCookiesPath() async {
    if (!await hasCookies()) {
      return null;
    }
    final file = await _cookiesFile();
    return file.path;
  }

  Future<List<Cookie>> collectWebViewCookies(List<String> urls) async {
    final manager = CookieManager.instance();
    final all = <Cookie>[];
    final seen = <String>{};

    for (final url in urls) {
      final cookies = await manager.getCookies(url: WebUri(url));
      for (final cookie in cookies) {
        final key = '${cookie.domain}|${cookie.name}';
        if (seen.add(key)) {
          all.add(cookie);
        }
      }
    }

    return all;
  }

  Future<SaveCookiesResult> saveYoutubeFromWebView() async {
    final cookies =
        await collectWebViewCookies(_youtubeCollectUrls);
    if (cookies.isEmpty) {
      return SaveCookiesResult(
        success: false,
        message: '未读取到任何 Cookie，请确认已完成登录',
      );
    }

    if (!NetscapeCookieWriter.looksYoutubeLoggedIn(cookies)) {
      return SaveCookiesResult(
        success: false,
        message: '似乎尚未登录 YouTube，请先登录后再保存',
      );
    }

    return _mergeAndSave(
      newCookies: cookies,
      platform: CookiePlatform.youtube,
      successLabel: 'YouTube',
    );
  }

  Future<SaveCookiesResult> saveXFromWebView() async {
    final cookies = await collectWebViewCookies(_xCollectUrls);
    if (cookies.isEmpty) {
      return SaveCookiesResult(
        success: false,
        message: '未读取到任何 Cookie，请确认已在 X 完成登录',
      );
    }

    if (!NetscapeCookieWriter.looksXLoggedIn(cookies)) {
      return SaveCookiesResult(
        success: false,
        message: '似乎尚未登录 X，请确认出现已登录状态后再保存',
      );
    }

    return _mergeAndSave(
      newCookies: cookies,
      platform: CookiePlatform.x,
      successLabel: 'X',
    );
  }

  Future<SaveCookiesResult> savePlatformFromWebView(CookiePlatform platform) async {
    final config = PlatformCookieConfig.forPlatform(platform);
    if (config == null) {
      return SaveCookiesResult(
        success: false,
        message: '不支持的平台',
      );
    }

    final cookies = await collectWebViewCookies(config.collectUrls);
    if (cookies.isEmpty) {
      return SaveCookiesResult(
        success: false,
        message: config.emptyMessage,
      );
    }

    if (!NetscapeCookieWriter.looksLoggedIn(cookies, platform)) {
      return SaveCookiesResult(
        success: false,
        message: config.notLoggedInMessage,
      );
    }

    return _mergeAndSave(
      newCookies: cookies,
      platform: platform,
      successLabel: config.title,
    );
  }

  Future<SaveCookiesResult> _mergeAndSave({
    required List<Cookie> newCookies,
    required CookiePlatform platform,
    required String successLabel,
  }) async {
    final existing = await _readFileContent();
    final keptLines = <String>[];

    for (final line in existing.split('\n')) {
      if (!NetscapeCookieWriter.isDataLine(line)) {
        continue;
      }
      if (NetscapeCookieWriter.isPlatformDomainLine(line, platform)) {
        continue;
      }
      keptLines.add(line);
    }

    final newLines = NetscapeCookieWriter.cookieLines(newCookies);
    final buffer = StringBuffer()
      ..writeln('# Netscape HTTP Cookie File')
      ..writeln('# Generated by MXDownloader')
      ..writeln('# https://curl.haxx.se/rfc/cookie_spec.html')
      ..writeln();

    for (final line in keptLines) {
      buffer.writeln(line);
    }
    for (final line in newLines) {
      buffer.writeln(line);
    }

    final file = await _cookiesFile();
    await file.writeAsString(buffer.toString());

    return SaveCookiesResult(
      success: true,
      message: '已保存 $successLabel Cookie（共 ${keptLines.length + newLines.length} 条）',
      path: file.path,
    );
  }

  Future<void> clearYoutubeCookies() async {
    await clearPlatformCookies(CookiePlatform.youtube);
  }

  Future<void> clearXCookies() async {
    await clearPlatformCookies(CookiePlatform.x);
  }

  Future<void> clearPlatformCookies(CookiePlatform platform) async {
    final existing = await _readFileContent();
    final keptLines = <String>[];

    for (final line in existing.split('\n')) {
      if (!NetscapeCookieWriter.isDataLine(line)) {
        continue;
      }
      if (NetscapeCookieWriter.isPlatformDomainLine(line, platform)) {
        continue;
      }
      keptLines.add(line);
    }

    final file = await _cookiesFile();
    if (keptLines.isEmpty) {
      if (await file.exists()) {
        await file.delete();
      }
      return;
    }

    final buffer = StringBuffer()
      ..writeln('# Netscape HTTP Cookie File')
      ..writeln('# Generated by MXDownloader')
      ..writeln('# https://curl.haxx.se/rfc/cookie_spec.html')
      ..writeln();

    for (final line in keptLines) {
      buffer.writeln(line);
    }
    await file.writeAsString(buffer.toString());
  }

  Future<void> clearCookies() async {
    final file = await _cookiesFile();
    if (await file.exists()) {
      await file.delete();
    }

    final manager = CookieManager.instance();
    await manager.deleteAllCookies();
  }
}

class SaveCookiesResult {
  SaveCookiesResult({
    required this.success,
    required this.message,
    this.path,
  });

  final bool success;
  final String message;
  final String? path;
}