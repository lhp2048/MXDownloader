import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../../core/utils/media_mime_util.dart';
import '../../core/utils/open_media_helper.dart';
import 'media_player_args.dart';

class MediaPlayerPage extends StatefulWidget {
  const MediaPlayerPage({required this.args, super.key});

  final MediaPlayerArgs args;

  @override
  State<MediaPlayerPage> createState() => _MediaPlayerPageState();
}

class _MediaPlayerPageState extends State<MediaPlayerPage> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  AudioPlayer? _audioPlayer;

  bool _loading = true;
  String? _error;
  bool _isVideo = false;
  bool _isAudio = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    final path = widget.args.filePath;
    _isVideo = isVideoFile(path);
    _isAudio = isAudioFile(path);

    try {
      if (_isVideo) {
        await _initVideo(path);
      } else if (_isAudio) {
        await _initAudio(path);
      } else {
        _error = '不支持在此播放的格式';
      }
    } catch (e) {
      _error = '播放失败: $e';
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _initVideo(String path) async {
    final controller = VideoPlayerController.file(File(path));
    await controller.initialize();
    if (!mounted) {
      await controller.dispose();
      return;
    }

    final aspectRatio = controller.value.aspectRatio;
    _videoController = controller;
    _chewieController = ChewieController(
      videoPlayerController: controller,
      autoPlay: true,
      aspectRatio: aspectRatio > 0 ? aspectRatio : 16 / 9,
      allowFullScreen: true,
      allowMuting: true,
      showControls: true,
      materialProgressColors: ChewieProgressColors(
        playedColor: Theme.of(context).colorScheme.primary,
        handleColor: Theme.of(context).colorScheme.primary,
        bufferedColor: Colors.white38,
        backgroundColor: Colors.white24,
      ),
    );
  }

  Future<void> _initAudio(String path) async {
    final player = AudioPlayer();
    await player.setFilePath(path);
    if (!mounted) {
      await player.dispose();
      return;
    }
    await player.play();
    _audioPlayer = player;
  }

  Future<void> _openExternal() async {
    if (!mounted) {
      return;
    }
    await openWithExternalApp(context, widget.args.filePath);
  }

  void _handleBack() {
    if (_chewieController?.isFullScreen ?? false) {
      _chewieController!.exitFullScreen();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  bool get _inFullScreen => _chewieController?.isFullScreen ?? false;

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.args.title ?? '播放';

    return PopScope(
      canPop: !_inFullScreen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: _isVideo ? Colors.black : null,
        appBar: AppBar(
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          backgroundColor: _isVideo ? Colors.black : null,
          foregroundColor: _isVideo ? Colors.white : null,
          leading: BackButton(onPressed: _handleBack),
          actions: [
            IconButton(
              tooltip: '外部播放器打开',
              onPressed: _openExternal,
              icon: const Icon(Icons.open_in_new),
            ),
          ],
        ),
        body: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _ErrorView(
        message: _error!,
        onExternal: _openExternal,
        onRetry: () {
          _chewieController?.dispose();
          _videoController?.dispose();
          _audioPlayer?.dispose();
          _chewieController = null;
          _videoController = null;
          _audioPlayer = null;
          setState(() {
            _loading = true;
            _error = null;
          });
          _initPlayer();
        },
      );
    }

    if (_isVideo && _chewieController != null) {
      return Center(
        child: Chewie(controller: _chewieController!),
      );
    }

    if (_isAudio && _audioPlayer != null) {
      return _AudioPlayerView(
        player: _audioPlayer!,
        title: widget.args.title ?? '音频',
      );
    }

    return _ErrorView(
      message: '无法播放此文件',
      onExternal: _openExternal,
    );
  }
}

class _AudioPlayerView extends StatelessWidget {
  const _AudioPlayerView({
    required this.player,
    required this.title,
  });

  final AudioPlayer player;
  final String title;

  String _formatDuration(Duration? duration) {
    if (duration == null) {
      return '--:--';
    }
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          Icon(
            Icons.audiotrack,
            size: 120,
            color: theme.colorScheme.primary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
          StreamBuilder<Duration?>(
            stream: player.durationStream,
            builder: (context, durationSnapshot) {
              final duration = durationSnapshot.data ?? Duration.zero;
              return StreamBuilder<Duration>(
                stream: player.positionStream,
                builder: (context, positionSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  final maxMs = duration.inMilliseconds;
                  final value = maxMs > 0
                      ? position.inMilliseconds.clamp(0, maxMs).toDouble()
                      : 0.0;

                  return Column(
                    children: [
                      Slider(
                        value: value,
                        max: maxMs > 0 ? maxMs.toDouble() : 1,
                        onChanged: maxMs > 0
                            ? (v) => player.seek(
                                  Duration(milliseconds: v.round()),
                                )
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatDuration(position)),
                            Text(_formatDuration(duration)),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          StreamBuilder<PlayerState>(
            stream: player.playerStateStream,
            builder: (context, snapshot) {
              final playing = snapshot.data?.playing ?? false;
              final processingState = snapshot.data?.processingState;

              if (processingState == ProcessingState.loading ||
                  processingState == ProcessingState.buffering) {
                return const SizedBox(
                  height: 64,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              return IconButton.filled(
                iconSize: 48,
                onPressed: () {
                  if (playing) {
                    player.pause();
                  } else {
                    player.play();
                  }
                },
                icon: Icon(playing ? Icons.pause : Icons.play_arrow),
              );
            },
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onExternal,
    this.onRetry,
  });

  final String message;
  final VoidCallback onExternal;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (onRetry != null)
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('重试'),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onExternal,
              icon: const Icon(Icons.open_in_new),
              label: const Text('用外部播放器打开'),
            ),
          ],
        ),
      ),
    );
  }
}
