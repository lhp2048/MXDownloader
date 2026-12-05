import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';

class DownloadNoticeListener extends ConsumerWidget {
  const DownloadNoticeListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<String?>(downloadNoticeProvider, (previous, next) {
      if (next == null || next.isEmpty) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(next)),
      );
      ref.read(downloadNoticeProvider.notifier).state = null;
    });

    return child;
  }
}
