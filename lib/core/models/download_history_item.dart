class DownloadHistoryItem {
  DownloadHistoryItem({
    required this.id,
    required this.title,
    required this.filePath,
    required this.sourceUrl,
    required this.downloadedAt,
    this.fileSizeBytes = 0,
    this.formatLabel = '',
  });

  final String id;
  final String title;
  final String filePath;
  final String sourceUrl;
  final DateTime downloadedAt;
  final int fileSizeBytes;
  final String formatLabel;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'sourceUrl': sourceUrl,
        'downloadedAt': downloadedAt.toIso8601String(),
        'fileSizeBytes': fileSizeBytes,
        'formatLabel': formatLabel,
      };

  factory DownloadHistoryItem.fromJson(Map<String, dynamic> json) {
    return DownloadHistoryItem(
      id: json['id'] as String,
      title: json['title'] as String,
      filePath: json['filePath'] as String,
      sourceUrl: json['sourceUrl'] as String,
      downloadedAt: DateTime.parse(json['downloadedAt'] as String),
      fileSizeBytes: json['fileSizeBytes'] as int? ?? 0,
      formatLabel: json['formatLabel'] as String? ?? '',
    );
  }
}
