import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../models/cookie_platform.dart';
import 'cookie_service.dart';

class YoutubeCookieImport {
  YoutubeCookieImport._();

  static Future<SaveCookiesResult?> pick() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
    );
    final path = picked?.files.single.path;
    if (path == null || path.isEmpty) {
      return null;
    }

    final content = await File(path).readAsString();
    return CookieService.instance.importNetscapeFile(
      content,
      requiredPlatform: CookiePlatform.youtube,
    );
  }
}
