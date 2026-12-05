import 'dart:io';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../utils/netscape_cookie_writer.dart';

class CookieService {
  CookieService._();

  static final CookieService instance = CookieService._();

  static const _collectUrls = [
    'https://www.youtube.com',
    'https://m.youtube.com',
    'https://accounts.google.com',
    'https://www.google.com',
  ];

  Future<File> _cookiesFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/${AppConstants.cookiesFileName}');
  }

  Future<bool> hasCookies() async {
    final file = await _cookiesFile();
    if (!await file.exists()) {
      return false;
    }
    return (await file.length()) > 0;
  }

  Future<String?> getCookiesPath() async {
    final file = await _cookiesFile();
    if (!await file.exists() || await file.length() == 0) {
      return null;
    }
    return file.path;
  }

  Future<List<Cookie>> collectWebViewCookies() async {
    final manager = CookieManager.instance();
    final all = <Cookie>[];
    final seen = <String>{};

    for (final url in _collectUrls) {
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

  Future<SaveCookiesResult> saveFromWebViewCookies() async {
    final cookies = await collectWebViewCookies();
    if (cookies.isEmpty) {
      return SaveCookiesResult(
        success: false,
        message: '未读取到任何 Cookie，请确认已完成登录',
      );
    }

    if (!NetscapeCookieWriter.looksLoggedIn(cookies)) {
      return SaveCookiesResult(
        success: false,
        message: '似乎尚未登录 YouTube，请先登录后再保存',
      );
    }

    final content = NetscapeCookieWriter.build(cookies);
    final file = await _cookiesFile();
    await file.writeAsString(content);

    return SaveCookiesResult(
      success: true,
      message: '已保存 ${cookies.length} 条 Cookie',
      path: file.path,
    );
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
