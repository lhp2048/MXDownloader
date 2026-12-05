class MediaPlayerArgs {
  const MediaPlayerArgs({
    required this.filePath,
    this.title,
  });

  final String filePath;
  final String? title;
}
