# MXDownloader

Android 分享视频下载 App，支持从 YouTube、X（Twitter）等应用分享链接到本应用，预览视频信息后选择画质并下载。

## 功能

- 接收系统分享的视频链接（text/plain）
- 手动粘贴 URL 解析
- 视频预览（标题、封面、时长、上传者）
- 画质选择：最佳 / 1080p / 720p / 480p / 小体积 / 仅音频
- 下载进度与取消
- 下载历史（打开、分享、删除）
- yt-dlp 版本查看与更新

## 本地环境

参考 [local.env](local.env)：

- Flutter: `C:\flutter\bin\flutter.bat`
- Python: `C:\Python310\python.exe`（开发用，App 内已内置）
- Node: `D:\Program Files\node-win-x64\node.exe`

## 构建

```powershell
cd D:\Users\mx\Desktop\MXDownloader
& C:\flutter\bin\flutter.bat pub get
& C:\flutter\bin\flutter.bat analyze
& C:\flutter\bin\flutter.bat build apk --debug
```

## 技术栈

- Flutter + Material 3
- [extractor](https://pub.dev/packages/extractor)（yt-dlp / FFmpeg）
- [share_handler](https://pub.dev/packages/share_handler)（分享接收）
- Riverpod + GoRouter

## 许可说明

本应用依赖 extractor / youtubedl-android（GPL-3.0）。仅供个人学习使用，请遵守各平台服务条款。
