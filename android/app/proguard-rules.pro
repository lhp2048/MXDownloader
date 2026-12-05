# ZipExtraField 通过反射注册，R8 混淆会导致 ExtraFieldUtils 初始化崩溃
-keep class * implements org.apache.commons.compress.archivers.zip.ZipExtraField {
    <init>();
}
-keep class org.apache.commons.compress.archivers.zip.ExtraFieldUtils { *; }
-keep class org.apache.commons.compress.archivers.zip.ZipFile { *; }

# gal / commons-imaging 引用了桌面 AWT，Android 上仅 dontwarn
-dontwarn java.awt.**
-dontwarn javax.imageio.**
-dontwarn org.apache.commons.imaging.**
-dontwarn org.tukaani.xz.**

# share_handler / ShareTarget
-keep class androidx.sharetarget.** { *; }
-keep class androidx.core.content.pm.** { *; }
-keep class com.shoutsocial.share_handler.** { *; }

# WebView
-keep class com.pichillilorenzo.flutter_inappwebview.** { *; }

# yt-dlp / FFmpeg native updater
-keep class com.yausername.youtubedl_android.** { *; }
-keep class com.yausername.ffmpeg.** { *; }
-keep class com.yausername.aria2c.** { *; }
-keep class com.ashishpipaliya.extractor.** { *; }
