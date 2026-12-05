import 'package:extractor/extractor.dart';

import '../utils/platform_download_config.dart';
import '../utils/url_parser.dart';
import '../utils/yt_dlp_options.dart';

class FormatOption {
  FormatOption({
    required this.label,
    required this.description,
    this.template,
    this.formatString,
    this.extractAudio = false,
    this.audioFormat,
  });

  final String label;
  final String description;
  final DownloadTemplate? template;
  final String? formatString;
  final bool extractAudio;
  final String? audioFormat;

  DownloadRequest toRequest({
    required String url,
    required String outputPath,
    required String processId,
    String? cookiesPath,
  }) {
    late DownloadRequest request;

    if (template != null) {
      request = DownloadTemplates.fromTemplate(
        url: url,
        outputPath: outputPath,
        template: template!,
        outputTemplate: '%(title)s.%(ext)s',
        processId: processId,
      );

      if (template != DownloadTemplate.audioOnly) {
        request.format = _videoFormatForUrl(url, request.format);
      }
    } else {
      request = DownloadRequest(
        url: url,
        outputPath: outputPath,
        outputTemplate: '%(title)s.%(ext)s',
        format: formatString,
        extractAudio: extractAudio,
        audioFormat: audioFormat,
        embedThumbnail: true,
        embedMetadata: true,
        processId: processId,
        noPlaylist: true,
      );
    }

    request.customOptions = YtDlpOptions.forDownload(
      url: url,
      isAudio: template == DownloadTemplate.audioOnly || extractAudio,
      cookiesPath: cookiesPath,
      existing: request.customOptions,
    );

    return request;
  }

  static String? _videoFormatForUrl(String url, String? defaultFormat) {
    final platformFormat = PlatformDownloadConfig.videoFormatForUrl(url);
    if (platformFormat != null) {
      return platformFormat;
    }
    if (UrlParser.isTwitterUrl(url)) {
      return 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best';
    }
    if (UrlParser.isYoutubeUrl(url)) {
      return 'bestvideo[ext=mp4]+bestaudio[ext=m4a]/best[ext=mp4]/best';
    }
    return defaultFormat;
  }

  static List<FormatOption> presets() {
    return [
      FormatOption(
        label: '最佳画质',
        description: DownloadTemplates.getDescription(DownloadTemplate.bestQuality),
        template: DownloadTemplate.bestQuality,
      ),
      FormatOption(
        label: '1080p',
        description: DownloadTemplates.getDescription(DownloadTemplate.video1080p),
        template: DownloadTemplate.video1080p,
      ),
      FormatOption(
        label: '720p',
        description: DownloadTemplates.getDescription(DownloadTemplate.video720p),
        template: DownloadTemplate.video720p,
      ),
      FormatOption(
        label: '480p',
        description: DownloadTemplates.getDescription(DownloadTemplate.video480p),
        template: DownloadTemplate.video480p,
      ),
      FormatOption(
        label: '小体积',
        description: DownloadTemplates.getDescription(DownloadTemplate.smallSize),
        template: DownloadTemplate.smallSize,
      ),
      FormatOption(
        label: '仅音频 MP3',
        description: '提取为 MP3 音频',
        template: DownloadTemplate.audioOnly,
      ),
      FormatOption(
        label: '仅音频 M4A',
        description: '提取为 M4A 音频',
        formatString: 'bestaudio/best',
        extractAudio: true,
        audioFormat: 'm4a',
      ),
    ];
  }
}
