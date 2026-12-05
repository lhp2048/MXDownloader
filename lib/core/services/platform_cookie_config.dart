import '../models/cookie_platform.dart';

class PlatformCookieConfig {
  PlatformCookieConfig({
    required this.platform,
    required this.title,
    required this.loginUrl,
    required this.collectUrls,
    required this.notLoggedInMessage,
    required this.emptyMessage,
  });

  final CookiePlatform platform;
  final String title;
  final String loginUrl;
  final List<String> collectUrls;
  final String notLoggedInMessage;
  final String emptyMessage;

  static PlatformCookieConfig? forPlatform(CookiePlatform platform) {
    switch (platform) {
      case CookiePlatform.youtube:
      case CookiePlatform.x:
        return null;
      case CookiePlatform.bilibili:
        return PlatformCookieConfig(
          platform: platform,
          title: '哔哩哔哩',
          loginUrl: 'https://passport.bilibili.com/login',
          collectUrls: const [
            'https://www.bilibili.com',
            'https://passport.bilibili.com',
            'https://m.bilibili.com',
          ],
          notLoggedInMessage: '似乎尚未登录 B 站，请先登录后再保存',
          emptyMessage: '未读取到 Cookie，请确认已完成 B 站登录',
        );
      case CookiePlatform.douyin:
        return PlatformCookieConfig(
          platform: platform,
          title: '抖音',
          loginUrl: 'https://www.douyin.com/',
          collectUrls: const [
            'https://www.douyin.com',
            'https://www.iesdouyin.com',
          ],
          notLoggedInMessage: '似乎尚未登录抖音，登录后请刷新页面再保存',
          emptyMessage: '未读取到 Cookie，请确认已在抖音完成登录',
        );
      case CookiePlatform.tiktok:
        return PlatformCookieConfig(
          platform: platform,
          title: 'TikTok',
          loginUrl: 'https://www.tiktok.com/login',
          collectUrls: const [
            'https://www.tiktok.com',
            'https://m.tiktok.com',
          ],
          notLoggedInMessage: '似乎尚未登录 TikTok，请先登录后再保存',
          emptyMessage: '未读取到 Cookie，请确认已在 TikTok 完成登录',
        );
      case CookiePlatform.instagram:
        return PlatformCookieConfig(
          platform: platform,
          title: 'Instagram',
          loginUrl: 'https://www.instagram.com/accounts/login/',
          collectUrls: const [
            'https://www.instagram.com',
          ],
          notLoggedInMessage: '似乎尚未登录 Instagram，请先登录后再保存',
          emptyMessage: '未读取到 Cookie，请确认已在 Instagram 完成登录',
        );
    }
  }

  static CookiePlatform? fromQueryParam(String? value) {
    switch (value) {
      case 'bilibili':
        return CookiePlatform.bilibili;
      case 'douyin':
        return CookiePlatform.douyin;
      case 'tiktok':
        return CookiePlatform.tiktok;
      case 'instagram':
        return CookiePlatform.instagram;
      default:
        return null;
    }
  }

  static String queryFor(CookiePlatform platform) {
    switch (platform) {
      case CookiePlatform.bilibili:
        return 'bilibili';
      case CookiePlatform.douyin:
        return 'douyin';
      case CookiePlatform.tiktok:
        return 'tiktok';
      case CookiePlatform.instagram:
        return 'instagram';
      case CookiePlatform.youtube:
        return 'youtube';
      case CookiePlatform.x:
        return 'x';
    }
  }
}