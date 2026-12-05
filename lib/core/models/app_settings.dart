import 'package:extractor/extractor.dart';

class AppSettings {
  AppSettings({
    this.defaultTemplate = DownloadTemplate.bestQuality,
    this.downloadDirectory,
    this.autoSaveToGallery = false,
    this.biometricLockEnabled = true,
    this.allowDeviceCredential = false,
    this.ytdlpVersion,
    this.ffmpegVersion,
  });

  DownloadTemplate defaultTemplate;
  String? downloadDirectory;
  bool autoSaveToGallery;
  bool biometricLockEnabled;
  bool allowDeviceCredential;
  String? ytdlpVersion;
  String? ffmpegVersion;

  Map<String, dynamic> toJson() => {
        'defaultTemplate': defaultTemplate.name,
        'downloadDirectory': downloadDirectory,
        'autoSaveToGallery': autoSaveToGallery,
        'biometricLockEnabled': biometricLockEnabled,
        'allowDeviceCredential': allowDeviceCredential,
        'ytdlpVersion': ytdlpVersion,
        'ffmpegVersion': ffmpegVersion,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final templateName = json['defaultTemplate'] as String? ?? 'bestQuality';
    return AppSettings(
      defaultTemplate: DownloadTemplate.values.firstWhere(
        (e) => e.name == templateName,
        orElse: () => DownloadTemplate.bestQuality,
      ),
      downloadDirectory: json['downloadDirectory'] as String?,
      autoSaveToGallery: json['autoSaveToGallery'] as bool? ?? false,
      biometricLockEnabled: json['biometricLockEnabled'] as bool? ?? true,
      allowDeviceCredential: json['allowDeviceCredential'] as bool? ?? false,
      ytdlpVersion: json['ytdlpVersion'] as String?,
      ffmpegVersion: json['ffmpegVersion'] as String?,
    );
  }

  AppSettings copyWith({
    DownloadTemplate? defaultTemplate,
    String? downloadDirectory,
    bool? autoSaveToGallery,
    bool? biometricLockEnabled,
    bool? allowDeviceCredential,
    String? ytdlpVersion,
    String? ffmpegVersion,
  }) {
    return AppSettings(
      defaultTemplate: defaultTemplate ?? this.defaultTemplate,
      downloadDirectory: downloadDirectory ?? this.downloadDirectory,
      autoSaveToGallery: autoSaveToGallery ?? this.autoSaveToGallery,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      allowDeviceCredential:
          allowDeviceCredential ?? this.allowDeviceCredential,
      ytdlpVersion: ytdlpVersion ?? this.ytdlpVersion,
      ffmpegVersion: ffmpegVersion ?? this.ffmpegVersion,
    );
  }
}
