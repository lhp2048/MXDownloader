import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_handler/share_handler.dart';

import '../../core/utils/url_parser.dart';

class ShareListener extends ConsumerStatefulWidget {
  const ShareListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ShareListener> createState() => _ShareListenerState();
}

class _ShareListenerState extends ConsumerState<ShareListener> {
  StreamSubscription<SharedMedia>? _shareSub;

  @override
  void initState() {
    super.initState();
    _initShareHandler();
  }

  Future<void> _initShareHandler() async {
    try {
      final handler = ShareHandler.instance;

      final initial = await handler
          .getInitialSharedMedia()
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      _handleSharedMedia(initial);

      _shareSub = handler.sharedMediaStream.listen(_handleSharedMedia);
    } catch (_) {
      // Share handler unavailable in tests or unsupported platforms.
    }
  }

  void _handleSharedMedia(SharedMedia? media) {
    if (media == null) {
      return;
    }

    final url = UrlParser.extractUrl(media.content);
    if (url == null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.push('/preview?url=${Uri.encodeComponent(url)}');
    });
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
