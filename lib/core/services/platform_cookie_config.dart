import '../models/cookie_platform.dart';
import '../utils/url_parser.dart';

class PlatformCookieConfig {
  PlatformCookieConfig({
    required this.platform,
    required this.title,
    required this.loginUrl,
    required this.collectUrls,
    required this.notLoggedInMessage,
    required this.emptyMessage,
    required this.hint,
    this.handlePopups = false,
    this.userAgent = mobileChromeUserAgent,
    this.desktopLayout = false,
    this.actionLabel = '登录',
  });

  final CookiePlatform platform;
  final String title;
  final String loginUrl;
  final List<String> collectUrls;
  final String notLoggedInMessage;
  final String emptyMessage;
  final String hint;
  final bool handlePopups;
  final String userAgent;
  final bool desktopLayout;
  final String actionLabel;

  static const mobileChromeUserAgent =
      'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static const desktopChromeUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  static const loginHint =
      '登录完成后点右上角「保存 Cookies」，再返回重试。';

  static PlatformCookieConfig forPlatform(CookiePlatform platform) {
    switch (platform) {
      case CookiePlatform.youtube:
        return PlatformCookieConfig(
          platform: platform,
          title: 'YouTube',
          loginUrl: 'https://accounts.google.com/ServiceLogin?'
              'service=youtube&continue=https://www.youtube.com',
          collectUrls: const [
            'https://www.youtube.com',
            'https://m.youtube.com',
            'https://accounts.google.com',
            'https://www.google.com',
          ],
          notLoggedInMessage: '似乎尚未登录 YouTube，请先登录后再保存',
          emptyMessage: '未读取到 Cookie，请确认已完成 YouTube 登录',
          hint: '在页面中登录 YouTube。若 Google 提示浏览器不安全，'
              '请改用浏览器插件导出 cookies.txt，再在设置里导入。',
          handlePopups: true,
        );
      case CookiePlatform.x:
        return PlatformCookieConfig(
          platform: platform,
          title: 'X',
          loginUrl: 'https://x.com/i/flow/login',
          collectUrls: const [
            'https://x.com',
            'https://twitter.com',
            'https://mobile.twitter.com',
          ],
          notLoggedInMessage: '似乎尚未登录 X，请确认出现已登录状态后再保存',
          emptyMessage: '未读取到 Cookie，请确认已在 X 完成登录',
          hint: '在页面中登录 X。受限或年龄限制的内容通常需要能看到该帖的账号。',
        );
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
          hint: '用哔哩哔哩 App 扫描页面上的二维码。扫码成功后点右上角「保存 Cookies」。',
          userAgent: desktopChromeUserAgent,
          desktopLayout: true,
          actionLabel: '扫码登录',
        );
      case CookiePlatform.douyin:
        return PlatformCookieConfig(
          platform: platform,
          title: '抖音',
          // 手机版首页会落到「打开 App」推广页。桌面扫码页才会出二维码。
          loginUrl: 'https://www.douyin.com/login_page'
              '?service=https%3A%2F%2Fwww.douyin.com%2F',
          collectUrls: const [
            'https://www.douyin.com',
            'https://www.iesdouyin.com',
            'https://sso.douyin.com',
          ],
          notLoggedInMessage: '似乎尚未登录抖音，请先扫码后再保存',
          emptyMessage: '未读取到 Cookie，请确认已用抖音 App 完成扫码',
          hint: '用抖音 App 扫描页面上的二维码。扫码成功后点右上角「保存 Cookies」。',
          userAgent: desktopChromeUserAgent,
          desktopLayout: true,
          actionLabel: '扫码登录',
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
          hint: '在页面中登录 TikTok。登录成功后点右上角保存。',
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
          hint: '在页面中登录 Instagram。私密或登录后才能看的内容需要保存 Cookie。',
        );
    }
  }

  static CookiePlatform? detect(String url) {
    if (UrlParser.isYoutubeUrl(url)) {
      return CookiePlatform.youtube;
    }
    if (UrlParser.isTwitterUrl(url)) {
      return CookiePlatform.x;
    }
    if (UrlParser.isBilibiliUrl(url)) {
      return CookiePlatform.bilibili;
    }
    if (UrlParser.isDouyinUrl(url)) {
      return CookiePlatform.douyin;
    }
    if (UrlParser.isTikTokUrl(url)) {
      return CookiePlatform.tiktok;
    }
    if (UrlParser.isInstagramUrl(url)) {
      return CookiePlatform.instagram;
    }
    return null;
  }

  static CookiePlatform? fromQueryParam(String? value) {
    switch (value) {
      case 'youtube':
        return CookiePlatform.youtube;
      case 'x':
        return CookiePlatform.x;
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

  static String loginRoute(CookiePlatform platform) {
    return '/platform-login?platform=${queryFor(platform)}';
  }
}
