import 'dart:ui';

class LocaleUtils {
  /// 시스템 언어를 감지하여 한국어, 일본어, 영어를 반환합니다.
  /// 한국이면 한국어, 일본이면 일본어, 나머지 국가는 영어로 설정
  static String getSystemLocale() {
    final locale = PlatformDispatcher.instance.locale;
    final languageCode = locale.languageCode;
    final countryCode = locale.countryCode;
    
    // 한국어
    if (languageCode == 'ko' || countryCode == 'KR') {
      return 'ko';
    }
    
    // 일본어
    if (languageCode == 'ja' || countryCode == 'JP') {
      return 'ja';
    }
    
    // 나머지는 영어
    return 'en';
  }
  
  /// 시스템 언어에 따른 달력 로케일을 반환합니다.
  static String getCalendarLocale() {
    final locale = getSystemLocale();
    
    switch (locale) {
      case 'ko':
        return 'ko_KR';
      case 'ja':
        return 'ja_JP';
      default:
        return 'en_US';
    }
  }
} 