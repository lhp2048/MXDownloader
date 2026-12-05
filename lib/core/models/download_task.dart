enum DownloadTaskStatus {
  pending,
  downloading,
  completed,
  failed,
  cancelled,
}

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    required this.formatLabel,
    this.status = DownloadTaskStatus.pending,
    this.progress = 0,
    this.etaSeconds = 0,
    this.outputPath,
    this.error,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String url;
  final String title;
  final String formatLabel;
  final DateTime createdAt;
  DownloadTaskStatus status;
  double progress;
  int etaSeconds;
  String? outputPath;
  String? error;

  DownloadTask copyWith({
    DownloadTaskStatus? status,
    double? progress,
    int? etaSeconds,
    String? outputPath,
    String? error,
  }) {
    return DownloadTask(
      id: id,
      url: url,
      title: title,
      formatLabel: formatLabel,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      etaSeconds: etaSeconds ?? this.etaSeconds,
      outputPath: outputPath ?? this.outputPath,
      error: error ?? this.error,
      createdAt: createdAt,
    );
  }
}
