import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class StoragePermissionHelper {
  StoragePermissionHelper._();

  static Future<bool> ensureDownloadAccess() async {
    if (!Platform.isAndroid) {
      return true;
    }

    if (await Permission.storage.isGranted) {
      return true;
    }

    final status = await Permission.storage.request();
    return status.isGranted;
  }
}
